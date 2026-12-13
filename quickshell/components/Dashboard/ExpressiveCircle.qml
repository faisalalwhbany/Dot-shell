// ExpressiveCircle.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import qs.themes 1.0
import qs.modules

Rectangle {
    id: circleComp

    property string title
    property real   value
    property string icon
    property string subText
    property string extraInfo:      ""
    property color  accentColor
    property color  containerColor: Qt.alpha(accentColor, 0.12)

    Layout.fillWidth: true; Layout.fillHeight: true
    radius: 36

    color: circleHover.containsMouse
           ? Qt.alpha(Theme.m3_surfaceContainerHigh, 0.95)
           : Theme.m3_surfaceContainer
    border.color: circleHover.containsMouse
                  ? Qt.alpha(circleComp.accentColor, 0.3)
                  : Qt.alpha(circleComp.accentColor, 0.12)
    border.width: 1
    Behavior on color        { ColorAnimation { duration: 250 } }
    Behavior on border.color { ColorAnimation { duration: 250 } }

    scale: circleHover.pressed ? 0.96 : (circleHover.containsMouse ? 1.02 : 1.0)
    Behavior on scale {
        NumberAnimation { duration: 300; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
    }

    // ── ظل منفصل ──
    Rectangle {
        anchors.fill: parent; radius: parent.radius
        color: "transparent"; z: -1
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled:        true
            shadowColor:          Qt.rgba(0, 0, 0, 0.10)
            shadowBlur:           1.0
            shadowVerticalOffset: 4
        }
    }

    Rectangle {
        anchors.fill: parent; radius: parent.radius
        color: circleComp.isCritical ? Qt.alpha("#FF5252", 0.08)
             : circleComp.isWarning  ? Qt.alpha("#FFC107", 0.08)
             : circleComp.containerColor
        Behavior on color { ColorAnimation { duration: 600 } }
    }

    Rectangle {
        anchors.fill: parent; anchors.margins: 1
        radius: parent.radius - 1; color: "transparent"
        border.color: Qt.alpha(Theme.m3_onSurface, 0.06); border.width: 1
    }

    property real animatedValue: 0.0
    Behavior on animatedValue {
        NumberAnimation { duration: 1200; easing.type: Easing.OutQuart }
    }
    onValueChanged: animatedValue = value

    readonly property bool isWarning:  animatedValue > 0.75
    readonly property bool isCritical: animatedValue > 0.90

    readonly property color activeColor:
        isCritical ? "#FF5252" :
        isWarning  ? "#FFC107" :
        accentColor

    MouseArea {
        id: circleHover; anchors.fill: parent
        hoverEnabled: true; cursorShape: Qt.ArrowCursor
    }

    ColumnLayout {
        anchors.centerIn: parent
        spacing: 14

        // ══════════════════════════════════════
        // الدائرة
        // ══════════════════════════════════════
        Item {
            width: 130; height: 130
            Layout.alignment: Qt.AlignHCenter

            // ── توهج خلفي ──
            Rectangle {
                anchors.centerIn: parent
                width: 100; height: 100; radius: 50
                color: Qt.alpha(circleComp.activeColor, 0.07)
                Behavior on color { ColorAnimation { duration: 400 } }
            }

            CircularProgressRing {
                anchors.fill:  parent
                progress:      circleComp.animatedValue
                strokeWidth:   7
                strokeMargin:  10
                //gapMultiplier: 2.0
                trackColor:    Qt.alpha(circleComp.accentColor, 0.15)
                ringColor:     circleComp.activeColor
                layer.enabled: false
                Behavior on ringColor { ColorAnimation { duration: 400 } }
            }

            // ── المحتوى المركزي ──
            ColumnLayout {
                anchors.centerIn: parent
                spacing: 2

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text:           circleComp.icon
                    font.pixelSize: 24
                    color:          circleComp.activeColor
                    Behavior on color { ColorAnimation { duration: 400 } }

                    SequentialAnimation on scale {
                        running: circleComp.isWarning; loops: Animation.Infinite
                        NumberAnimation { to: 1.15; duration: 900; easing.type: Easing.OutQuad }
                        NumberAnimation { to: 1.00; duration: 900; easing.type: Easing.InQuad  }
                    }
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text:           Math.round(circleComp.animatedValue * 100) + "%"
                    font.pixelSize: 20; font.weight: Font.Black
                    color:          Theme.m3_onSurface
                }
            }
        }

        // ══════════════════════════════════════
        // النصوص
        // ══════════════════════════════════════
        ColumnLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 6

            Text {
                Layout.alignment: Qt.AlignHCenter
                text:           circleComp.title
                font.pixelSize: 14; font.weight: Font.Bold
                color:          Theme.m3_onSurface
            }

            Text {
                Layout.alignment:    Qt.AlignHCenter
                Layout.fillWidth:    true
                Layout.maximumWidth: circleComp.width - 32
                visible:             circleComp.extraInfo !== ""
                text:                circleComp.extraInfo
                font.pixelSize:      9
                color:               Qt.alpha(Theme.m3_onSurface, 0.45)
                elide:               Text.ElideRight
                horizontalAlignment: Text.AlignHCenter
            }

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                height: 26; width: subLabel.implicitWidth + 20; radius: 13
                color: Qt.alpha(circleComp.activeColor, 0.14)
                Behavior on color { ColorAnimation { duration: 400 } }

                Text {
                    id: subLabel
                    anchors.centerIn: parent
                    text:           circleComp.subText
                    font.pixelSize: 12; font.weight: Font.Bold
                    color:          circleComp.activeColor
                    Behavior on color { ColorAnimation { duration: 400 } }
                }
            }

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                height: 24; width: warnLabel.implicitWidth + 16; radius: 12
                visible: circleComp.isWarning
                opacity: circleComp.isWarning ? 1.0 : 0.0
                Behavior on opacity { NumberAnimation { duration: 300 } }
                color: circleComp.isCritical
                    ? Qt.alpha("#FF5252", 0.15)
                    : Qt.alpha("#FFC107", 0.15)

                Text {
                    id: warnLabel
                    anchors.centerIn: parent
                    text:           circleComp.isCritical ? "⚠ حرج" : "⚠ مرتفع"
                    font.pixelSize: 11; font.weight: Font.Bold
                    color:          circleComp.isCritical ? "#FF5252" : "#FFC107"
                }
            }
        }
    }
}