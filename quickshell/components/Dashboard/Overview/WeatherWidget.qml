// WeatherWidget.qml
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.themes 1.0
import qs.services

WidgetCard {
    id: weatherRoot

    radius: 20
    backgroundStyle: "accentGradient"
    accentColor: weatherColor
    accentOpacityStart: 0.22
    accentOpacityEnd: 0.60
    borderOpacity: 0.20
    shadowOpacityAmount: 0.14

    Behavior on border.color {
        ColorAnimation { duration: 600 }
    }

    readonly property string temp: WeatherService.loading
        ? "--°"
        : WeatherService.temperature + "°"

    readonly property string condition: WeatherService.errorText !== ""
        ? WeatherService.errorText
        : WeatherService.weatherText

    readonly property string icon: iconFromState(WeatherService.weatherState)
    readonly property bool isLoading: WeatherService.loading

    readonly property color weatherColor: {
        const s = (WeatherService.weatherState || "").toLowerCase()
        if (s === "clear")  return "#F4A261"
        if (s === "rainy")  return "#4895EF"
        if (s === "snowy")  return "#AED9E0"
        if (s === "stormy") return "#7B2FBE"
        if (s === "cloudy") return "#6B7FD7"
        return Theme.m3_primary
    }

    function iconFromState(state) {
        const s = (state || "").toLowerCase()
        if      (s === "clear")  return "󰖙"
        else if (s === "cloudy") return "󰖐"
        else if (s === "rainy")  return "󰖗"
        else if (s === "snowy")  return "󰼶"
        else if (s === "stormy") return "󰙰"
        else                     return "󰖐"
    }

    Rectangle {
        anchors.right: parent.right
        anchors.top: parent.top
        width: 70
        height: 70
        radius: 35
        color: Qt.alpha(weatherRoot.weatherColor, 0.08)

        Behavior on color {
            ColorAnimation { duration: 600 }
        }
    }

    Rectangle {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: 8
        anchors.bottomMargin: 8
        width: 40
        height: 40
        radius: 20
        color: Qt.alpha(weatherRoot.weatherColor, 0.06)

        Behavior on color {
            ColorAnimation { duration: 600 }
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 14

        Item {
            width: 64
            height: 64
            Layout.alignment: Qt.AlignVCenter

            Rectangle {
                anchors.centerIn: parent
                width: 58
                height: 58
                radius: 29
                color: Qt.alpha(weatherRoot.weatherColor, 0.15)

                Behavior on color {
                    ColorAnimation { duration: 600 }
                }

                SequentialAnimation on scale {
                    loops: Animation.Infinite
                    running: !weatherRoot.isLoading
                    NumberAnimation {
                        to: 1.08
                        duration: 2000
                        easing.type: Easing.OutSine
                    }
                    NumberAnimation {
                        to: 1.00
                        duration: 2000
                        easing.type: Easing.InSine
                    }
                }
            }

            Text {
                id: weatherIcon
                anchors.centerIn: parent
                text: weatherRoot.icon
                font.pixelSize: 38
                color: weatherRoot.weatherColor

                Behavior on color {
                    ColorAnimation { duration: 600 }
                }

                onTextChanged: iconAnim.restart()

                SequentialAnimation {
                    id: iconAnim
                    NumberAnimation {
                        target: weatherIcon
                        property: "scale"
                        to: 0.7
                        duration: 120
                        easing.type: Easing.OutCubic
                    }
                    NumberAnimation {
                        target: weatherIcon
                        property: "scale"
                        to: 1.0
                        duration: 260
                        easing.type: Easing.OutBack
                        easing.overshoot: 0.6
                    }
                }

                RotationAnimation on rotation {
                    from: 0
                    to: 360
                    duration: 20000
                    loops: Animation.Infinite
                    running: WeatherService.weatherState === "clear"
                }
            }

            Rectangle {
                anchors.fill: parent
                radius: 32
                color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.70)
                visible: weatherRoot.isLoading

                Text {
                    anchors.centerIn: parent
                    text: "󰔟"
                    font.pixelSize: 22
                    color: Qt.alpha(Theme.m3_onSurface, 0.40)

                    RotationAnimation on rotation {
                        from: 0
                        to: 360
                        duration: 1200
                        loops: Animation.Infinite
                        running: weatherRoot.isLoading
                    }
                }
            }
        }

        ColumnLayout {
            spacing: 4
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter

            Text {
                text: weatherRoot.temp
                font.pixelSize: 30
                font.weight: Font.Black
                color: Theme.m3_onSurface
                Layout.fillWidth: true

                Behavior on text {
                    SequentialAnimation {
                        NumberAnimation {
                            target: parent
                            property: "opacity"
                            to: 0
                            duration: 100
                        }
                        PropertyAction {}
                        NumberAnimation {
                            target: parent
                            property: "opacity"
                            to: 1
                            duration: 200
                        }
                    }
                }
            }

            Text {
                text: weatherRoot.condition
                font.pixelSize: 11
                font.weight: Font.Medium
                color: Qt.alpha(Theme.m3_onSurface, 0.60)
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            Rectangle {
                height: 18
                radius: 9
                implicitWidth: refreshRow.implicitWidth + 10
                color: Qt.alpha(weatherRoot.weatherColor, 0.12)
                border.color: Qt.alpha(weatherRoot.weatherColor, 0.20)
                border.width: 1

                Behavior on color {
                    ColorAnimation { duration: 600 }
                }

                RowLayout {
                    id: refreshRow
                    anchors.centerIn: parent
                    spacing: 3

                    Text {
                        text: "󰔣"
                        font.pixelSize: 8
                        color: weatherRoot.weatherColor
                    }

                    Text {
                        text: WeatherService.errorText !== "" ? "تعذر التحديث" : "محدث تلقائيًا"
                        font.pixelSize: 8
                        font.weight: Font.Medium
                        color: Qt.alpha(Theme.m3_onSurface, 0.55)
                    }
                }
            }
        }
    }
}