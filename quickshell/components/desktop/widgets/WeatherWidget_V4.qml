import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.services
import qs.components.desktop



M3WidgetSurface {
    id: root

    implicitWidth: 420
    implicitHeight: contentColumn.implicitHeight + 56

    // ألوان محلية
    readonly property color textCol:    Theme.m3_onSurface
    readonly property color dimTextCol: Theme.m3_onSurfaceVariant
    readonly property color dividerCol: Qt.alpha(Theme.m3_outlineVariant, 0.4)
    readonly property color badgeBg:    Theme.m3_primaryContainer
    readonly property color badgeText:  Theme.m3_onPrimaryContainer
    readonly property color cardBgCol:  Qt.alpha(Theme.m3_surfaceContainerHigh, 0.55)

    function degreeText(value) {
        return WeatherService.loading ? "--°" : (String(value) + "°")
    }

    function safeText(value, fallback) {
        return (value === undefined || value === null || value === "") ? fallback : String(value)
    }

    function humidityLabel(value) {
        if (WeatherService.loading || value === undefined || value === null) return "--"
        if (value < 30) return "منخفضة"
        if (value < 60) return "معتدلة"
        if (value < 80) return "مرتفعة"
        return "عالية"
    }

    LayoutMirroring.enabled: false
    LayoutMirroring.childrenInherit: true

    ColumnLayout {
        id: contentColumn
        anchors.fill: parent
        anchors.margins: 28
        spacing: 24

        // ─── 1. الرأس ────────────────────────────────────────────────
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.max(topCol.implicitHeight, bigTempText.implicitHeight)

            Column {
                id: topCol
                anchors.left: parent.left
                anchors.top: parent.top
                width: Math.max(120, parent.width - bigTempText.implicitWidth - 20)
                spacing: 14

                Rectangle {
                    width: Math.min(parent.width, Math.max(120, cityNameText.implicitWidth + 30))
                    height: 32
                    radius: 8
                    color: root.badgeBg

                    Text {
                        id: cityNameText
                        anchors.centerIn: parent
                        width: parent.width - 16
                        text: WeatherService.loading
                            ? "جاري التحديث..."
                            : root.safeText(WeatherService.resolvedCityName, "--")
                        color: root.badgeText
                        font.pixelSize: 14
                        font.weight: Font.Bold
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        wrapMode: Text.NoWrap
                    }
                }

                RowLayout {
                    width: parent.width
                    spacing: 12
                    layoutDirection: Qt.LeftToRight

                    Text {
                        text: WeatherService.loading ? "…" : root.safeText(WeatherService.weatherEmoji, "☀️")
                        font.pixelSize: 32
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Text {
                        Layout.fillWidth: true
                        text: WeatherService.loading
                            ? "جاري تحميل الطقس..."
                            : root.safeText(WeatherService.weatherText, "--")
                        color: root.textCol
                        font.pixelSize: 22
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                        wrapMode: Text.NoWrap
                    }
                }

                Text {
                    text: "المحسوسة: " + root.degreeText(WeatherService.feelsLike)
                    color: root.textCol
                    font.pixelSize: 18
                }

                Text {
                    text: "العظمى " + root.degreeText(WeatherService.tempHigh) + " · الصغرى " + root.degreeText(WeatherService.tempLow)
                    color: root.textCol
                    font.pixelSize: 18
                }
            }

            Text {
                id: bigTempText
                anchors.right: parent.right
                anchors.verticalCenter: topCol.verticalCenter
                text: root.degreeText(WeatherService.tempNow)
                color: root.textCol
                font.pixelSize: 110
                font.weight: Font.Light
                font.letterSpacing: -4
            }
        }

        // ─── 2. الساعات ──────────────────────────────────────────────
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 130
            radius: 28
            color: root.cardBgCol

            RowLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 8
                layoutDirection: Qt.LeftToRight

                Repeater {
                    model: Math.min(6, WeatherService.hourlyTemps.length)

                    delegate: ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 12

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: ((WeatherService.hourlyTemps[index] ?? "--") + "°")
                            color: root.textCol
                            font.pixelSize: 16
                            font.weight: Font.Medium
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: (WeatherService.hourlyEmojis && WeatherService.hourlyEmojis.length > index)
                                ? root.safeText(WeatherService.hourlyEmojis[index], "☀️")
                                : "☀️"
                            font.pixelSize: 26
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: index === 0
                                ? "الآن"
                                : root.safeText(WeatherService.hourlyLabels[index], "--")
                            color: root.dimTextCol
                            font.pixelSize: 14
                            font.weight: Font.Medium
                        }
                    }
                }
            }
        }

        // ─── 3. التفاصيل الحالية ─────────────────────────────────────
        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: 14
            rowSpacing: 14

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 96
                radius: 24
                color: root.cardBgCol

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Text { text: "💧"; font.pixelSize: 20 }
                        Text {
                            Layout.fillWidth: true
                            text: "الرطوبة"
                            color: root.dimTextCol
                            font.pixelSize: 13
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                            wrapMode: Text.NoWrap
                        }
                    }

                    Text {
                        text: WeatherService.loading ? "--%"
                            : (root.safeText(WeatherService.humidity, "--") + "%")
                        color: root.textCol
                        font.pixelSize: 22
                        font.weight: Font.DemiBold
                    }

                    Text {
                        text: root.humidityLabel(WeatherService.humidity)
                        color: root.dimTextCol
                        font.pixelSize: 13
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                        wrapMode: Text.NoWrap
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 96
                radius: 24
                color: root.cardBgCol

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Text { text: "🌬️"; font.pixelSize: 20 }
                        Text {
                            Layout.fillWidth: true
                            text: "سرعة الرياح"
                            color: root.dimTextCol
                            font.pixelSize: 13
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                            wrapMode: Text.NoWrap
                        }
                    }

                    Text {
                        text: WeatherService.loading ? "--"
                            : root.safeText(WeatherService.wind, "--")
                        color: root.textCol
                        font.pixelSize: 22
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                        wrapMode: Text.NoWrap
                    }

                    Text {
                        text: "السرعة الحالية"
                        color: root.dimTextCol
                        font.pixelSize: 13
                        font.weight: Font.Medium
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 96
                radius: 24
                color: root.cardBgCol

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Text { text: "🌅"; font.pixelSize: 20 }
                        Text {
                            Layout.fillWidth: true
                            text: "الشروق"
                            color: root.dimTextCol
                            font.pixelSize: 13
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                            wrapMode: Text.NoWrap
                        }
                    }

                    Text {
                        text: WeatherService.loading ? "--"
                            : root.safeText(WeatherService.sunrise, "--")
                        color: root.textCol
                        font.pixelSize: 22
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                        wrapMode: Text.NoWrap
                    }

                    Text {
                        text: "بالتوقيت المحلي"
                        color: root.dimTextCol
                        font.pixelSize: 13
                        font.weight: Font.Medium
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 96
                radius: 24
                color: root.cardBgCol

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Text { text: "🌇"; font.pixelSize: 20 }
                        Text {
                            Layout.fillWidth: true
                            text: "الغروب"
                            color: root.dimTextCol
                            font.pixelSize: 13
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                            wrapMode: Text.NoWrap
                        }
                    }

                    Text {
                        text: WeatherService.loading ? "--"
                            : root.safeText(WeatherService.sunset, "--")
                        color: root.textCol
                        font.pixelSize: 22
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                        wrapMode: Text.NoWrap
                    }

                    Text {
                        text: "بالتوقيت المحلي"
                        color: root.dimTextCol
                        font.pixelSize: 13
                        font.weight: Font.Medium
                    }
                }
            }
        }

        // ─── 4. التوقع الأسبوعي ─────────────────────────────────────
        Rectangle {
            id: weeklyCard
            Layout.fillWidth: true
            Layout.preferredHeight: expanded ? (weeklyInner.implicitHeight + 24) : 64
            radius: 28
            color: root.cardBgCol
            clip: true

            property bool expanded: true

            Behavior on Layout.preferredHeight {
                NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
            }

            ColumnLayout {
                id: weeklyInner
                anchors.fill: parent
                anchors.margins: 12
                spacing: 0

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40
                    radius: 18
                    color: "transparent"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        spacing: 10
                        layoutDirection: Qt.LeftToRight

                        Text {
                            text: weeklyCard.expanded ? "▾" : "▸"
                            color: root.dimTextCol
                            font.pixelSize: 16
                            font.weight: Font.Bold
                        }

                        Text {
                            Layout.fillWidth: true
                            text: "توقعات الأيام القادمة"
                            color: root.textCol
                            font.pixelSize: 18
                            font.weight: Font.DemiBold
                            horizontalAlignment: Text.AlignLeft
                            elide: Text.ElideRight
                            wrapMode: Text.NoWrap
                        }

                        Text {
                            text: weeklyCard.expanded ? "إخفاء" : "إظهار"
                            color: root.dimTextCol
                            font.pixelSize: 14
                            font.weight: Font.Medium
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: weeklyCard.expanded = !weeklyCard.expanded
                    }
                }

                Item { Layout.preferredHeight: 8 }

                Item {
                    Layout.fillWidth: true
                    implicitHeight: weeklyCard.expanded ? weeklyList.implicitHeight : 0
                    clip: true
                    visible: implicitHeight > 0

                    Behavior on implicitHeight {
                        NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
                    }

                    ColumnLayout {
                        id: weeklyList
                        anchors.left: parent.left
                        anchors.right: parent.right
                        spacing: 0

                        Repeater {
                            model: Math.min(6, WeatherService.forecastDays.length)

                            delegate: ColumnLayout {
                                readonly property var dayData: WeatherService.forecastDays[index] || ({})
                                Layout.fillWidth: true
                                spacing: 0

                                RowLayout {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 56
                                    Layout.leftMargin: 12
                                    Layout.rightMargin: 12
                                    spacing: 12
                                    layoutDirection: Qt.LeftToRight

                                    Text {
                                        Layout.fillWidth: true
                                        text: root.safeText(dayData.day, "--")
                                        color: root.textCol
                                        font.pixelSize: 18
                                        font.weight: Font.Medium
                                        horizontalAlignment: Text.AlignLeft
                                        elide: Text.ElideRight
                                        wrapMode: Text.NoWrap
                                    }

                                    Text {
                                        text: ((dayData.maxTemp ?? "--") + "°")
                                        color: root.textCol
                                        font.pixelSize: 18
                                        font.weight: Font.DemiBold
                                    }

                                    Text {
                                        text: ((dayData.minTemp ?? "--") + "°")
                                        color: root.dimTextCol
                                        font.pixelSize: 18
                                        font.weight: Font.Medium
                                    }

                                    Item { Layout.preferredWidth: 4 }

                                    Text {
                                        text: root.safeText(dayData.emoji, "☀️")
                                        font.pixelSize: 26
                                    }
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 1
                                    color: root.dividerCol
                                    visible: index < (Math.min(6, WeatherService.forecastDays.length) - 1)
                                    Layout.leftMargin: 12
                                    Layout.rightMargin: 12
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}