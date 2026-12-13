import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.services
import qs.components.desktop



M3WidgetSurface {
    id: root

    implicitWidth: 450
    implicitHeight: 600

    // ألوان محلية تعتمد على Theme مباشرةً
    readonly property color textCol:          Theme.m3_onSurface
    readonly property color secondaryTextCol: Theme.m3_onSurfaceVariant
    readonly property color accentBarCol:     Theme.m3_primary
    readonly property color accentBarBg:      Qt.alpha(Theme.m3_outlineVariant, 0.25)
    readonly property color dividerCol:       Qt.alpha(Theme.m3_outlineVariant, 0.3)

    function degreeText(value) {
        return WeatherService.loading ? "--°" : (String(value) + "°")
    }

    function safeText(value, fallback) {
        return (value === undefined || value === null || value === "") ? fallback : String(value)
    }

    Item {
        anchors.fill: parent
        anchors.margins: 25

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            // ─── قسم الرأس ──────────────────────────────────────────
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 120
                spacing: 0

                ColumnLayout {
                    Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
                    spacing: 0

                    Text {
                        text: WeatherService.loading ? "جاري التحديث..." : root.safeText(WeatherService.resolvedCityName, "--")
                        color: root.textCol
                        font.pixelSize: 22
                        font.weight: Font.DemiBold
                        font.letterSpacing: -0.5
                        elide: Text.ElideRight
                        wrapMode: Text.NoWrap
                    }

                    Text {
                        text: root.degreeText(WeatherService.tempNow)
                        color: root.textCol
                        font.pixelSize: 84
                        font.weight: Font.Light
                        font.letterSpacing: -4
                    }
                }

                Item { Layout.fillWidth: true }

                ColumnLayout {
                    Layout.alignment: Qt.AlignRight | Qt.AlignTop
                    spacing: 4

                    Text {
                        text: root.safeText(WeatherService.weatherEmoji, "☀️")
                        font.pixelSize: 32
                        Layout.alignment: Qt.AlignRight
                    }

                    Text {
                        text: WeatherService.loading ? "--" : root.safeText(WeatherService.weatherText, "--")
                        color: root.secondaryTextCol
                        font.pixelSize: 16
                        Layout.alignment: Qt.AlignRight
                        elide: Text.ElideRight
                        wrapMode: Text.NoWrap
                    }

                    Text {
                        text: "↑ " + root.degreeText(WeatherService.tempHigh) + "  ↓ " + root.degreeText(WeatherService.tempLow)
                        color: root.secondaryTextCol
                        font.pixelSize: 15
                        Layout.alignment: Qt.AlignRight
                    }

                    Text {
                        text: "المحسوسة: " + root.degreeText(WeatherService.feelsLike)
                        color: root.secondaryTextCol
                        font.pixelSize: 14
                        Layout.alignment: Qt.AlignRight
                    }
                }
            }

            // ─── فاصل ───────────────────────────────────────────────
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: root.dividerCol
            }

            // ─── قسم ساعات اليوم ────────────────────────────────────
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 130
                spacing: 12

                Repeater {
                    model: Math.min(5, WeatherService.hourlyTemps.length)

                    delegate: Column {
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: index === 0 ? "الآن" : root.safeText(WeatherService.hourlyLabels[index], "--")
                            color: root.secondaryTextCol
                            font.pixelSize: 13
                            font.weight: Font.Medium
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: (WeatherService.hourlyEmojis && WeatherService.hourlyEmojis.length > index)
                                ? root.safeText(WeatherService.hourlyEmojis[index], "☀️")
                                : root.safeText(WeatherService.weatherEmoji, "☀️")
                            font.pixelSize: 24
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: ((WeatherService.hourlyTemps[index] ?? "--") + "°")
                            color: root.textCol
                            font.pixelSize: 18
                            font.weight: Font.Bold
                        }
                    }
                }
            }

            // ─── فاصل ───────────────────────────────────────────────
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: root.dividerCol
            }

            // ─── قسم التوقع الأسبوعي ────────────────────────────────
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 4

                Repeater {
                    model: Math.min(6, WeatherService.forecastDays.length)

                    delegate: RowLayout {
                        readonly property var dayData: WeatherService.forecastDays[index] || ({})

                        Layout.fillWidth: true
                        Layout.preferredHeight: 44
                        spacing: 12

                        Text {
                            text: root.safeText(dayData.day, "--")
                            color: root.textCol
                            font.pixelSize: 17
                            font.weight: Font.Medium
                            Layout.preferredWidth: 88
                            Layout.minimumWidth: 88
                            horizontalAlignment: Text.AlignLeft
                            elide: Text.ElideRight
                            wrapMode: Text.NoWrap
                        }

                        Text {
                            text: root.safeText(dayData.emoji, "☀️")
                            font.pixelSize: 22
                            Layout.preferredWidth: 28
                        }

                        Text {
                            text: ((dayData.minTemp ?? "--") + "°")
                            color: root.secondaryTextCol
                            font.pixelSize: 15
                            Layout.preferredWidth: 38
                            horizontalAlignment: Text.AlignRight
                        }

                        Rectangle {
                            readonly property var days: WeatherService.forecastDays || []

                            readonly property real globalMin: {
                                if (!days.length) return 0
                                let min = Number(days[0].minTemp) || 0
                                for (let i = 1; i < days.length; ++i) {
                                    const v = Number(days[i].minTemp)
                                    if (!isNaN(v)) min = Math.min(min, v)
                                }
                                return min
                            }

                            readonly property real globalMax: {
                                if (!days.length) return 0
                                let max = Number(days[0].maxTemp) || 0
                                for (let i = 1; i < days.length; ++i) {
                                    const v = Number(days[i].maxTemp)
                                    if (!isNaN(v)) max = Math.max(max, v)
                                }
                                return max
                            }

                            readonly property real globalRange: Math.max(1, globalMax - globalMin)
                            readonly property real dayMin: Number(dayData.minTemp) || 0
                            readonly property real dayMax: Number(dayData.maxTemp) || 0
                            readonly property real dayRange: Math.max(1, dayMax - dayMin)

                            Layout.fillWidth: true
                            Layout.preferredHeight: 5
                            radius: 3
                            color: root.accentBarBg

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                anchors.leftMargin: ((parent.dayMin - parent.globalMin) / parent.globalRange) * parent.width
                                width: Math.max(18, (parent.dayRange / parent.globalRange) * parent.width)
                                height: parent.height
                                radius: 3
                                color: index === 0 ? root.accentBarCol : Qt.alpha(root.accentBarCol, 0.78)

                                Behavior on width {
                                    NumberAnimation { duration: 400; easing.type: Easing.OutCubic }
                                }

                                Behavior on anchors.leftMargin {
                                    NumberAnimation { duration: 400; easing.type: Easing.OutCubic }
                                }
                            }
                        }

                        Text {
                            text: ((dayData.maxTemp ?? "--") + "°")
                            color: root.textCol
                            font.pixelSize: 15
                            font.weight: Font.Bold
                            Layout.preferredWidth: 38
                        }
                    }
                }
            }

            Item { Layout.fillHeight: true }
        }
    }
}