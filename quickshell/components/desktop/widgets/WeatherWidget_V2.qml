import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.services
import qs.Config
import qs.components.desktop



M3WidgetSurface {
    id: root

    implicitWidth: 344
    implicitHeight: 430

    readonly property bool loading: WeatherService.loading
    readonly property int hourlyCount: Math.min(4, WeatherService.hourlyTemps.length)

    // ─── Header ───────────────────────────────────────────────
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 22
        spacing: 16

        // City + icon
        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3

                Text {
                    text: WeatherService.resolvedCityName || "Unknown location"
                    color: Theme.m3_onSurface
                    font.pixelSize: 20
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                Text {
                    text: WeatherService.desc || "—"
                    color: Theme.m3_onSurfaceVariant
                    font.pixelSize: 13
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }

            Rectangle {
                width: 54
                height: 54
                radius: 16
                color: Theme.m3_primaryContainer
                antialiasing: true

                Text {
                    anchors.centerIn: parent
                    text: WeatherService.weatherEmoji
                    font.pixelSize: 26
                    color: Theme.m3_onPrimaryContainer
                }
            }
        }

        // ─── Temperature + stats ──────────────────────────────
        RowLayout {
            Layout.fillWidth: true
            spacing: 14

            Text {
                text: (WeatherService.tempNow ?? "--") + "°"
                color: Theme.m3_onSurface
                font.family: Appearance.fontchang
                font.pixelSize: 105
                font.weight: Font.Black
                font.letterSpacing: 2
                Layout.alignment: Qt.AlignVCenter
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                radius: 14
                color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.6)
                implicitHeight: 80
                antialiasing: true

                GridLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    columns: 2
                    rowSpacing: 6
                    columnSpacing: 12

                    Text {
                        text: "H: " + (WeatherService.tempHigh ?? "--") + "°"
                        color: Theme.m3_onSurface
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }
                    Text {
                        text: "L: " + (WeatherService.tempLow ?? "--") + "°"
                        color: Theme.m3_onSurface
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }
                    Text {
                        text: "Feels " + (WeatherService.feelsLike ?? "--") + "°"
                        color: Theme.m3_onSurfaceVariant
                        font.pixelSize: 12
                    }
                    Text {
                        text: "Hum " + (WeatherService.humidity ?? "--") + "%"
                        color: Theme.m3_onSurfaceVariant
                        font.pixelSize: 12
                    }
                }
            }
        }

        // ─── Wind + UV row ────────────────────────────────────
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 36
                radius: 10
                color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.6)
                antialiasing: true

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 6

                    Text { text: "💨"; font.pixelSize: 14 }
                    Text {
                        text: (WeatherService.windSpeed ?? "--") + " km/h"
                        color: Theme.m3_onSurfaceVariant
                        font.pixelSize: 12
                        font.weight: Font.Medium
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 36
                radius: 10
                color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.6)
                antialiasing: true

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 6

                    Text { text: "☀️"; font.pixelSize: 14 }
                    Text {
                        text: "UV " + (WeatherService.uvIndex ?? "--")
                        color: Theme.m3_onSurfaceVariant
                        font.pixelSize: 12
                        font.weight: Font.Medium
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 36
                radius: 10
                color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.6)
                antialiasing: true

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 6

                    Text { text: "💧"; font.pixelSize: 14 }
                    Text {
                        text: (WeatherService.precipChance ?? "--") + "%"
                        color: Theme.m3_onSurfaceVariant
                        font.pixelSize: 12
                        font.weight: Font.Medium
                    }
                }
            }
        }

        // ─── Divider ──────────────────────────────────────────
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: Qt.alpha(Theme.m3_outline, 0.12)
        }

        // ─── Hourly forecast ──────────────────────────────────
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 10

            Text {
                text: "Hourly forecast"
                color: Theme.m3_onSurfaceVariant
                font.pixelSize: 11
                font.weight: Font.DemiBold
                opacity: 0.85
                font.letterSpacing: 0.4
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 7

                Repeater {
                    model: root.hourlyCount

                    delegate: Rectangle {
                        required property int index

                        Layout.fillWidth: true
                        Layout.preferredHeight: 90
                        radius: 16
                        antialiasing: true

                        color: index === 0
                            ? Qt.alpha(Theme.m3_secondaryContainer, 0.7)
                            : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.5)

                        border.width: index === 0 ? 1 : 0
                        border.color: Qt.alpha(Theme.m3_primary, 0.30)

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 9
                            spacing: 3

                            Text {
                                text: WeatherService.hourlyLabels[index] || "--"
                                color: Theme.m3_onSurfaceVariant
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                                horizontalAlignment: Text.AlignHCenter
                                Layout.fillWidth: true
                            }

                            Item { Layout.fillHeight: true }

                            Text {
                                text: WeatherService.hourlyEmojis?.[index]
                                    ?? WeatherService.weatherEmoji
                                font.pixelSize: 18
                                color: Theme.m3_onSurfaceVariant
                                horizontalAlignment: Text.AlignHCenter
                                Layout.fillWidth: true
                            }

                            Text {
                                text: (WeatherService.hourlyTemps[index] ?? "--") + "°"
                                color: Theme.m3_onSurface
                                font.pixelSize: 15
                                font.weight: Font.Bold
                                horizontalAlignment: Text.AlignHCenter
                                Layout.fillWidth: true
                            }
                        }
                    }
                }
            }
        }

        // ─── Sunrise / Sunset ─────────────────────────────────
        RowLayout {
            Layout.fillWidth: true
            spacing: 0

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Text { text: "🌅"; font.pixelSize: 13 }
                Text {
                    text: WeatherService.sunrise || "--:--"
                    color: Theme.m3_onSurfaceVariant
                    font.pixelSize: 12
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                layoutDirection: Qt.RightToLeft

                Text { text: "🌇"; font.pixelSize: 13 }
                Text {
                    text: WeatherService.sunset || "--:--"
                    color: Theme.m3_onSurfaceVariant
                    font.pixelSize: 12
                }
            }
        }

        Item { Layout.fillHeight: true }
    }

    // ─── Loading overlay ──────────────────────────────────────
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        visible: root.loading
        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.88)

        Column {
            anchors.centerIn: parent
            spacing: 10

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "⟳"
                font.pixelSize: 24
                color: Theme.m3_primary

                RotationAnimator on rotation {
                    from: 0; to: 360
                    duration: 1200
                    loops: Animation.Infinite
                    running: root.loading
                }
            }

            Text {
                text: "Updating weather…"
                color: Theme.m3_onSurfaceVariant
                font.pixelSize: 13
                font.weight: Font.Medium
            }
        }
    }
}