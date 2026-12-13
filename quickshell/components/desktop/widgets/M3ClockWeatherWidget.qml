// M3ClockWeatherWidget.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import qs.themes 1.0
import qs.services

M3WidgetSurface {
    id: root
    width: 520
    height: expanded ? 350 : 210

    // ── الأنيميشن الأصلي للارتفاع ──
    Behavior on height {
        NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
    }

    property bool expanded: true
    
    // ── خاصية لمعرفة ما إذا كان الماوس فوق أي من البطاقتين ──
    property bool isCardHovered: leftHover.hovered || rightHover.hovered

    // ── الوقت من ClockTimeService Singleton ──
    readonly property string timeText: ClockTimeService.displayTime
    readonly property string dateText: ClockTimeService.formatDate("dddd · d MMM")

    // ── الطقس من WeatherService Singleton ──
    readonly property string cityName:     WeatherService.resolvedCityName
    readonly property string weatherText:  WeatherService.weatherText
    readonly property string weatherEmoji: WeatherService.weatherEmoji
    readonly property int    temperature:  WeatherService.temperature
    readonly property int    tempHigh:     WeatherService.tempHigh
    readonly property int    tempLow:      WeatherService.tempLow
    readonly property int    humidity:     WeatherService.humidity
    readonly property int    windSpeed:    WeatherService.windSpeed
    readonly property bool   loading:      WeatherService.loading
    readonly property string errorText:    WeatherService.errorText

    function weatherAccent() {
        switch (root.weatherEmoji) {
        case "☀":  return Theme.m3_tertiaryContainer
        case "🌤":  return Theme.m3_secondaryContainer
        case "⛅":  return Theme.m3_secondaryContainer
        case "☁":  return Theme.m3_secondaryContainer
        case "🌫":  return Theme.m3_surfaceContainerHigh
        case "🌦":  return Theme.m3_primaryContainer
        case "🌧":  return Theme.m3_primaryContainer
        case "⛈":  return Theme.m3_errorContainer
        case "❄":  return Theme.m3_primaryContainer
        default:    return Theme.m3_secondaryContainer
        }
    }

    function weatherOnAccent() {
        switch (root.weatherEmoji) {
        case "☀":  return Theme.m3_onTertiaryContainer
        case "🌤":  return Theme.m3_onSecondaryContainer
        case "⛅":  return Theme.m3_onSecondaryContainer
        case "☁":  return Theme.m3_onSecondaryContainer
        case "🌫":  return Theme.m3_onSurface
        case "🌦":  return Theme.m3_onPrimaryContainer
        case "🌧":  return Theme.m3_onPrimaryContainer
        case "⛈":  return Theme.m3_onErrorContainer
        case "❄":  return Theme.m3_onPrimaryContainer
        default:    return Theme.m3_onSecondaryContainer
        }
    }

    // ── الخلفية والتأثيرات الزخرفية ──
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: "transparent"
        border.width: 1
        // يظهر الإطار فقط عند التركيز على البطاقات
        border.color: root.isCardHovered ? Qt.alpha(Theme.m3_outlineVariant, 0.3) : "transparent"
        Behavior on border.color { ColorAnimation { duration: 200 } }

        gradient: Gradient {
            GradientStop { position: 0.0;  color: Qt.alpha(Theme.m3_primary, root.isCardHovered ? 0.15 : 0.10) }
            GradientStop { position: 0.38; color: "transparent" }
            GradientStop { position: 1.0;  color: Qt.alpha(Theme.m3_tertiary, root.isCardHovered ? 0.12 : 0.08) }
        }
    }

    Rectangle {
        width: parent.width * 0.72
        height: 1
        radius: 1
        anchors.top: parent.top
        anchors.topMargin: 1
        anchors.horizontalCenter: parent.horizontalCenter
        color: Qt.alpha("white", 0.12)
    }

    Rectangle {
        width: 120
        height: 120
        radius: 34
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: -34
        anchors.bottomMargin: -46
        color: Qt.alpha(Theme.m3_tertiaryContainer, 0.16)
        visible: expanded
    }

    Rectangle {
        width: 84
        height: 84
        radius: 28
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.leftMargin: -24
        anchors.topMargin: -24
        color: Qt.alpha(Theme.m3_primaryContainer, 0.12)
    }

    // ── الهيكل الرئيسي للبطاقات ──
    RowLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 16

        // ── البطاقة اليسرى ──
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 28
            color: Qt.alpha(Theme.m3_surface, 0.34)
            border.width: 1
            border.color: Qt.alpha(Theme.m3_outlineVariant, leftHover.hovered ? 0.3 : 0.14) // تمييز البطاقة عند المرور
            
            Behavior on border.color { ColorAnimation { duration: 200 } }

            // التفاعل الخاص بالبطاقة اليسرى فقط
            HoverHandler { id: leftHover }
            TapHandler { onTapped: root.expanded = !root.expanded }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 10

                Rectangle {
                    Layout.alignment: Qt.AlignLeft
                    width: cityRow.implicitWidth + 22
                    height: 34
                    radius: 17
                    color: Qt.alpha(Theme.m3_primaryContainer, 0.88)

                    RowLayout {
                        id: cityRow
                        anchors.centerIn: parent
                        spacing: 6

                        Text {
                            text: "●"
                            font.pixelSize: 8
                            color: Theme.m3_onPrimaryContainer
                            opacity: 0.8
                        }

                        Text {
                            text: root.cityName
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            color: Theme.m3_onPrimaryContainer
                        }
                    }
                }

                Text {
                    text: root.timeText
                    font.pixelSize: expanded ? 46 : 40
                    font.weight: Font.Black
                    color: Theme.m3_onSurface
                    font.letterSpacing: 1.5
                    renderType: Text.NativeRendering

                    // ── الأنيميشن الأصلي لحجم الخط ──
                    Behavior on font.pixelSize {
                        NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
                    }
                }

                Rectangle {
                    Layout.alignment: Qt.AlignLeft
                    width: dateRow.implicitWidth + 24
                    height: 40
                    radius: 20
                    color: Qt.alpha(Theme.m3_secondaryContainer, 0.84)
                    border.width: 1
                    border.color: Qt.alpha(Theme.m3_onSecondaryContainer, 0.10)

                    RowLayout {
                        id: dateRow
                        anchors.centerIn: parent
                        spacing: 8

                        Text {
                            text: "◷"
                            font.pixelSize: 13
                            color: Theme.m3_onSecondaryContainer
                            opacity: 0.82
                        }

                        Text {
                            text: root.dateText
                            font.pixelSize: 15
                            font.weight: Font.Medium
                            color: Theme.m3_onSecondaryContainer
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                // ── قسم التفاصيل المصغرة ──
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    visible: root.expanded
                    opacity: root.expanded ? 1.0 : 0.0
                    Behavior on opacity { NumberAnimation { duration: 250 } }

                    Repeater {
                        model: [
                            { icon: "⇡", label: "High", value: root.tempHigh + "°", progress: 0.7, color: Theme.m3_error },
                            { icon: "⇣", label: "Low", value: root.tempLow + "°", progress: 0.4, color: Theme.m3_primary },
                            { icon: "💨", label: "Wind", value: root.windSpeed + " km", progress: 0.6, color: Theme.m3_tertiary }
                        ]

                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            height: 56
                            radius: 18
                            color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.72)
                            border.width: 1
                            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.10)

                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: 4

                                RowLayout {
                                    spacing: 4
                                    Text {
                                        text: modelData.icon
                                        font.pixelSize: 12
                                        color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.82)
                                    }
                                    Text {
                                        text: modelData.value
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                        color: Theme.m3_onSurface
                                    }
                                }

                                Rectangle {
                                    Layout.alignment: Qt.AlignHCenter
                                    width: 36
                                    height: 3
                                    radius: 1.5
                                    color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.15)
                                    Rectangle {
                                        width: parent.width * modelData.progress
                                        height: parent.height
                                        radius: 1.5
                                        color: modelData.color
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // ── البطاقة اليمنى ──
        Rectangle {
            Layout.preferredWidth: expanded ? 176 : 150
            Layout.fillHeight: true
            radius: 30
            color: Qt.alpha(root.weatherAccent(), 0.88)
            border.width: 1
            border.color: rightHover.hovered ? Qt.alpha("white", 0.4) : Qt.alpha(root.weatherOnAccent(), 0.10) // تمييز البطاقة عند المرور
            clip: true

            Behavior on border.color { ColorAnimation { duration: 200 } }

            // التفاعل الخاص بالبطاقة اليمنى فقط
            HoverHandler { id: rightHover }
            TapHandler { onTapped: root.expanded = !root.expanded }

            // ── الأنيميشن الأصلي للعرض ──
            Behavior on Layout.preferredWidth {
                NumberAnimation { duration: 380; easing.type: Easing.OutCubic }
            }

            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                visible: root.loading
                opacity: 0.18
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "transparent" }
                    GradientStop { position: 0.5; color: Qt.alpha("white", 0.6) }
                    GradientStop { position: 1.0; color: "transparent" }
                }

                SequentialAnimation on x {
                    running: root.loading
                    loops: Animation.Infinite
                    NumberAnimation { from: -200; to: 200; duration: 1200; easing.type: Easing.InOutSine }
                }
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 10

                Rectangle {
                    Layout.alignment: Qt.AlignRight
                    width: 46
                    height: 46
                    radius: 23
                    color: Qt.alpha(root.weatherOnAccent(), 0.12)

                    Text {
                        anchors.centerIn: parent
                        text: root.weatherEmoji
                        font.pixelSize: 24
                    }
                }

                Text {
                    text: root.loading ? "—" : root.temperature + "°"
                    font.pixelSize: expanded ? 52 : 46
                    font.weight: Font.Black
                    color: root.weatherOnAccent()

                    // ── الأنيميشن الأصلي لحجم خط الحرارة ──
                    Behavior on font.pixelSize {
                        NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
                    }
                }

                Text {
                    text: root.weatherText
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                    color: root.weatherOnAccent()
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }

                Text {
                    text: root.errorText !== ""
                        ? root.errorText
                        : "Humidity " + root.humidity + "%"
                    font.pixelSize: 12
                    color: Qt.alpha(root.weatherOnAccent(), 0.76)
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }

                Item { Layout.fillHeight: true }

                Rectangle {
                    Layout.fillWidth: true
                    height: 50
                    radius: 18
                    color: Qt.alpha(root.weatherOnAccent(), 0.10)
                    border.width: 1
                    border.color: Qt.alpha(root.weatherOnAccent(), 0.08)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        spacing: 8

                        Text {
                            text: "⇡ " + root.tempHigh + "°"
                            font.pixelSize: 13
                            font.weight: Font.Medium
                            color: root.weatherOnAccent()
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: "⇣ " + root.tempLow + "°"
                            font.pixelSize: 13
                            font.weight: Font.Medium
                            color: root.weatherOnAccent()
                        }
                    }
                }
            }
        }
    }
}