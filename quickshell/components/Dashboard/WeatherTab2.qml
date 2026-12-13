// WeatherTab.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell.Io
import qs.themes 1.0

ColumnLayout {
    id: weatherRoot
    spacing: 16
    Layout.fillWidth: true
    Layout.fillHeight: true

    // ===== البيانات الحالية =====
    property string city:         "Rabigh"
    property string temp:         "--°"
    property string feelsLike:    "--°"
    property string desc:         "جاري التحميل..."
    property string humidity:     "--%"
    property string wind:         "--"
    property string uvIndex:      "--"
    property string weatherState: "clear"
    property bool   loading:      true

    // ===== بيانات الأسبوع =====
    property var forecastDays: []

    // ===== خريطة الحالات =====
    readonly property var stateMap: ({
        "clear":  { icon: "󰖙", grad0: "#4FACFE", grad1: "#0078D4" },
        "cloudy": { icon: "󰖐", grad0: "#8E9EAB", grad1: "#506070" },
        "rainy":  { icon: "󰖗", grad0: "#4B6CB7", grad1: "#182848" },
        "snowy":  { icon: "󰼶", grad0: "#A8EDEA", grad1: "#5B8DEF" },
        "stormy": { icon: "󰖓", grad0: "#373B44", grad1: "#1C1C2E" },
        "other":  { icon: "󰖕", grad0: "#2193B0", grad1: "#0D4F6C" }
    })

    readonly property var state: stateMap[weatherState] || stateMap["other"]

    // ===== مساعد تحديد الحالة =====
    function resolveState(desc) {
        const d = desc.toLowerCase();
        if      (d.includes("clear") || d.includes("sun"))                        return "clear";
        else if (d.includes("thunder") || d.includes("storm"))                    return "stormy";
        else if (d.includes("rain")  || d.includes("drizzle"))                    return "rainy";
        else if (d.includes("snow")  || d.includes("ice") || d.includes("blizzard")) return "snowy";
        else if (d.includes("cloud") || d.includes("overcast"))                   return "cloudy";
        else                                                                       return "other";
    }

    // ===== جلب البيانات الحالية =====
    Process {
        id: weatherProc
        command: ["bash", "-c",
            "curl -s 'wttr.in/" + weatherRoot.city +
            "?format=%t|%f|%C|%h|%w|%u'"]

        stdout: StdioCollector {
            onStreamFinished: {
                weatherRoot.loading = false;
                const parts = text.trim().split("|");
                if (parts.length >= 6) {
                    weatherRoot.temp      = parts[0].replace("+", "");
                    weatherRoot.feelsLike = parts[1].replace("+", "");
                    weatherRoot.desc      = parts[2];
                    weatherRoot.humidity  = parts[3];
                    weatherRoot.wind      = parts[4];
                    weatherRoot.uvIndex   = parts[5];
                    weatherRoot.weatherState = weatherRoot.resolveState(parts[2]);
                }
            }
        }
    }

    // ===== جلب بيانات الأسبوع (JSON) =====
    Process {
        id: forecastProc
        command: ["bash", "-c",
            "curl -s 'wttr.in/" + weatherRoot.city + "?format=j1'"]

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const json = JSON.parse(text.trim());
                    const weather = json.weather;
                    const days = ["اليوم", "غداً", "بعد غد"];
                    const dayNames = ["الأحد","الاثنين","الثلاثاء","الأربعاء","الخميس","الجمعة","السبت"];

                    let result = [];
                    for (let i = 0; i < weather.length && i < 3; i++) {
                        const w = weather[i];
                        const date = new Date(w.date);
                        const desc = w.hourly[4].weatherDesc[0].value;
                        result.push({
                            day:     i === 0 ? "اليوم" : i === 1 ? "غداً" : dayNames[date.getDay()],
                            maxTemp: w.maxtempC + "°",
                            minTemp: w.mintempC + "°",
                            desc:    desc,
                            icon:    weatherRoot.stateMap[weatherRoot.resolveState(desc)]?.icon ?? "󰖕",
                            state:   weatherRoot.resolveState(desc)
                        });
                    }
                    weatherRoot.forecastDays = result;
                } catch(e) {
                    console.warn("forecast parse error:", e);
                }
            }
        }
    }

    Timer {
        interval: 600000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            weatherRoot.loading = true;
            weatherProc.running  = false;
            weatherProc.running  = true;
            forecastProc.running = false;
            forecastProc.running = true;
        }
    }

    // ===== البطاقة الرئيسية =====
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 220
        radius: 36
        clip: true

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop {
                    position: 0.0
                    color: weatherRoot.state.grad0
                    Behavior on color { ColorAnimation { duration: 900; easing.type: Easing.InOutCubic } }
                }
                GradientStop {
                    position: 1.0
                    color: weatherRoot.state.grad1
                    Behavior on color { ColorAnimation { duration: 900; easing.type: Easing.InOutCubic } }
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(1,1,1,0.08) }
                GradientStop { position: 1.0; color: Qt.rgba(0,0,0,0.15) }
            }
        }

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.25)
            visible: weatherRoot.loading
            opacity: weatherRoot.loading ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 300 } }

            Text {
                anchors.centerIn: parent
                text: "󰦗"
                font.pixelSize: 36
                color: "white"
                opacity: 0.7

                SequentialAnimation on rotation {
                    running: weatherRoot.loading
                    loops: Animation.Infinite
                    NumberAnimation { to: 360; duration: 1200; easing.type: Easing.Linear }
                }
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 32
            anchors.rightMargin: 24
            anchors.topMargin: 28
            anchors.bottomMargin: 28
            spacing: 0

            ColumnLayout {
                spacing: 0
                Layout.fillWidth: true

                RowLayout {
                    spacing: 8
                    Text {
                        text: "󰍍"
                        font.pixelSize: 14
                        color: Qt.rgba(1,1,1,0.75)
                    }
                    Text {
                        text: weatherRoot.city
                        font.pixelSize: 15
                        font.weight: Font.Medium
                        color: Qt.rgba(1,1,1,0.85)
                    }
                }

                Text {
                    id: tempLabel
                    text: weatherRoot.temp
                    font.pixelSize: 76
                    font.weight: Font.Black
                    color: "white"
                    lineHeight: 0.9

                    Behavior on text {
                        SequentialAnimation {
                            NumberAnimation { target: tempLabel; property: "opacity"; to: 0; duration: 150 }
                            PropertyAction { }
                            NumberAnimation { target: tempLabel; property: "opacity"; to: 1; duration: 250 }
                        }
                    }
                }

                Text {
                    text: weatherRoot.desc
                    font.pixelSize: 16
                    font.weight: Font.Medium
                    color: Qt.rgba(1,1,1,0.85)
                }

                RowLayout {
                    spacing: 6
                    Text {
                        text: "يشعر كـ"
                        font.pixelSize: 12
                        color: Qt.rgba(1,1,1,0.6)
                    }
                    Text {
                        text: weatherRoot.feelsLike
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        color: Qt.rgba(1,1,1,0.75)
                    }
                }
            }

            Item {
                Layout.preferredWidth: 110
                Layout.fillHeight: true

                Text {
                    id: weatherIcon
                    anchors.centerIn: parent
                    text: weatherRoot.state.icon
                    font.pixelSize: 90
                    color: "white"
                    opacity: 0.88

                    Behavior on text {
                        SequentialAnimation {
                            NumberAnimation { target: weatherIcon; property: "opacity"; to: 0; duration: 200 }
                            NumberAnimation { target: weatherIcon; property: "scale"; to: 0.8; duration: 150 }
                            PropertyAction { }
                            ParallelAnimation {
                                NumberAnimation { target: weatherIcon; property: "opacity"; to: 0.88; duration: 350 }
                                NumberAnimation {
                                    target: weatherIcon; property: "scale"
                                    to: 1.0; duration: 400
                                    easing.type: Easing.OutBack; easing.overshoot: 0.5
                                }
                            }
                        }
                    }

                    SequentialAnimation on y {
                        running: true
                        loops: Animation.Infinite
                        NumberAnimation { to: -8; duration: 2200; easing.type: Easing.InOutSine }
                        NumberAnimation { to:  8; duration: 2200; easing.type: Easing.InOutSine }
                    }
                }
            }
        }

        Text {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 12
            text: "󰔟 " + Qt.formatTime(new Date(), "hh:mm")
            font.pixelSize: 10
            color: Qt.rgba(1, 1, 1, 0.45)
        }
    }

    // ===== صف بطاقات التفاصيل =====
    RowLayout {
        Layout.fillWidth: true
        spacing: 10

        DetailCard {
            icon: "󰖝"
            title: "الرطوبة"
            value: weatherRoot.humidity
            accent: Qt.alpha(Theme.m3_secondaryContainer, 0.9)
            iconColor: Theme.m3_secondary
        }

        DetailCard {
            icon: "󰩙"
            title: "الرياح"
            value: weatherRoot.wind
            accent: Qt.alpha(Theme.m3_tertiaryContainer, 0.9)
            iconColor: Theme.m3_tertiary
        }

        DetailCard {
            icon: "󰛨"
            title: "الأشعة"
            value: "UV " + weatherRoot.uvIndex
            accent: Qt.alpha(Theme.m3_primaryContainer, 0.9)
            iconColor: Theme.m3_primary
        }
    }

    // ===== توقعات الأسبوع =====
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: forecastColumn.implicitHeight + 28
        radius: 28
        color: Theme.m3_surfaceContainer
        border.color: Qt.alpha(Theme.m3_outline, 0.1)
        border.width: 1

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Qt.rgba(0, 0, 0, 0.07)
            shadowBlur: 0.6
            shadowVerticalOffset: 3
        }

        ColumnLayout {
            id: forecastColumn
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                topMargin: 14
                leftMargin: 18
                rightMargin: 18
            }
            spacing: 0

            // ===== رأس القسم =====
            RowLayout {
                Layout.fillWidth: true
                Layout.bottomMargin: 10

                Text {
                    text: "󰖐"
                    font.pixelSize: 15
                    color: Theme.m3_primary
                }
                Text {
                    text: "توقعات الأيام القادمة"
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    color: Theme.m3_onSurface
                    Layout.leftMargin: 6
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: weatherRoot.city
                    font.pixelSize: 11
                    color: Theme.m3_onSurfaceVariant
                    opacity: 0.6
                }
            }

            // ===== فاصل =====
            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.alpha(Theme.m3_outline, 0.1)
                Layout.bottomMargin: 8
            }

            // ===== قائمة الأيام =====
            Repeater {
                model: weatherRoot.forecastDays

                delegate: Rectangle {
                    id: dayRow
                    Layout.fillWidth: true
                    height: 52
                    radius: 16
                    color: "transparent"

                    // hover effect
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: dayRow.color = Qt.alpha(Theme.m3_primary, 0.06)
                        onExited:  dayRow.color = "transparent"
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        spacing: 12

                        // أيقونة الطقس
                        Rectangle {
                            width: 36; height: 36
                            radius: 18
                            color: Qt.alpha(
                                weatherRoot.stateMap[modelData.state]?.grad0 ?? Theme.m3_primary,
                                0.15
                            )

                            Text {
                                anchors.centerIn: parent
                                text: modelData.icon
                                font.pixelSize: 18
                                color: weatherRoot.stateMap[modelData.state]?.grad0 ?? Theme.m3_primary
                            }
                        }

                        // اسم اليوم
                        Text {
                            text: modelData.day
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                            color: Theme.m3_onSurface
                            Layout.preferredWidth: 70
                        }

                        // الوصف
                        Text {
                            text: modelData.desc
                            font.pixelSize: 12
                            color: Theme.m3_onSurfaceVariant
                            opacity: 0.75
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }

                        // درجات الحرارة
                        RowLayout {
                            spacing: 6

                            Text {
                                text: modelData.maxTemp
                                font.pixelSize: 14
                                font.weight: Font.Bold
                                color: Theme.m3_onSurface
                            }

                            Text {
                                text: "/"
                                font.pixelSize: 12
                                color: Theme.m3_onSurfaceVariant
                                opacity: 0.4
                            }

                            Text {
                                text: modelData.minTemp
                                font.pixelSize: 12
                                color: Theme.m3_onSurfaceVariant
                                opacity: 0.65
                            }
                        }
                    }
                }
            }

            // placeholder أثناء التحميل
            Item {
                Layout.fillWidth: true
                height: 52
                visible: weatherRoot.forecastDays.length === 0

                RowLayout {
                    anchors.centerIn: parent
                    spacing: 8

                    Text {
                        text: "󰦗"
                        font.pixelSize: 16
                        color: Theme.m3_onSurfaceVariant
                        opacity: 0.5

                        SequentialAnimation on rotation {
                            running: weatherRoot.forecastDays.length === 0
                            loops: Animation.Infinite
                            NumberAnimation { to: 360; duration: 1200; easing.type: Easing.Linear }
                        }
                    }
                    Text {
                        text: "جاري تحميل التوقعات..."
                        font.pixelSize: 13
                        color: Theme.m3_onSurfaceVariant
                        opacity: 0.6
                    }
                }
            }

            Item { height: 6 }
        }
    }

    // ===== DetailCard Component =====
    component DetailCard: Rectangle {
        id: detailCard
        property string icon
        property string title
        property string value
        property color  accent
        property color  iconColor

        Layout.fillWidth: true
        Layout.preferredHeight: 90
        radius: 24
        color: accent
        border.color: Qt.alpha(detailCard.iconColor, 0.15)
        border.width: 1

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Qt.rgba(0, 0, 0, 0.07)
            shadowBlur: 0.5
            shadowVerticalOffset: 2
        }

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 4

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: detailCard.icon
                font.pixelSize: 26
                color: detailCard.iconColor
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: detailCard.value
                font.pixelSize: 15
                font.weight: Font.Bold
                color: Theme.m3_onSurface
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: detailCard.title
                font.pixelSize: 11
                color: Theme.m3_onSurfaceVariant
                opacity: 0.75
            }
        }
    }
}
