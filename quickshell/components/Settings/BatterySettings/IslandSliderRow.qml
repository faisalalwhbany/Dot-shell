// IslandSliderRow.qml
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.services
import qs.modules

Rectangle {
    id: row

    property string icon: "󰂁"
    property string iconName: ""
    property string label: ""
    property int from: 0
    property int to: 100
    property int current: 0
    property bool active: true
    property color accent: Theme.m3_tertiary

    readonly property bool useMaterial: iconName !== "" || (icon !== "" && /^[a-z0-9_]+$/.test(icon))
    readonly property string resolvedIcon: iconName !== "" ? iconName : icon

    signal picked(int value)

    function toPercent(v) { return (v - from) / (to - from) * 100 }
    function fromPercent(p) { return Math.round(from + (p / 100) * (to - from)) }

    Layout.fillWidth: true
    Layout.leftMargin: 4
    Layout.rightMargin: 4
    height: 74
    radius: 20
    opacity: active ? 1.0 : 0.42
    color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
    border.width: 1

    Behavior on opacity { NumberAnimation { duration: 220 } }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        spacing: 12

        Rectangle {
            width: 38; height: 38; radius: 13
            color: Qt.alpha(row.accent, 0.15)

            MaterialSymbol {
                visible: row.useMaterial
                anchors.centerIn: parent
                icon: row.resolvedIcon
                size: 19
                filled: true
                color: row.accent
            }

            Text {
                visible: !row.useMaterial
                anchors.centerIn: parent
                text: row.icon
                font.pixelSize: 17
                color: row.accent
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    text: row.label
                    font.pixelSize: 13
                    font.weight: Font.Bold
                    color: Theme.m3_onSurface
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }

                Rectangle {
                    height: 22
                    implicitWidth: valBadgeTxt.implicitWidth + 12
                    radius: 11
                    color: Qt.alpha(row.accent, 0.16)

                    Text {
                        id: valBadgeTxt
                        anchors.centerIn: parent
                        text: row.current + "%"
                        font.pixelSize: 11
                        font.weight: Font.Black
                        color: row.accent
                    }
                }
            }

            StyleSlider {
                Layout.fillWidth: true
                Layout.preferredHeight: 32
                size: "s"
                from: 0; to: 100; stepSize: 1
                value: row.toPercent(row.current)
                enabled: row.active
                showToolTip: false; iconText: ""; scrollEnabled: false
                onUserMoved:    function(v) { row.picked(row.fromPercent(v)) }
                onUserReleased: function(v) { row.picked(row.fromPercent(v)) }
            }
        }
    }
}