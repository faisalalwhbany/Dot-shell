import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
// تأكد من وجود ملف Theme.qml في مسار صحيح
import qs.themes

Item {
    id: root
    anchors.fill: parent
    
    LayoutMirroring.enabled: true
    LayoutMirroring.childrenInherit: true

    // ==========================================
    // المتغيرات الديناميكية
    // ==========================================
    property var weatherData: null
    property int selectedDayIndex: 0

    property string currentTemp: "--"
    property string feelsLike: "--"
    property string weatherDesc: "جاري الجلب..."
    property string weatherIcon: "⌛"
    property string minTemp: "--"
    property string maxTemp: "--"
    property string windSpeed: "--"
    property string humidity: "--" // تأكد أن هذه القيمة تحتوي على علامة % مثل "63%"
    property string visibility: "--"
    property string pressure: "--"
    property string cloudCover: "--"
    property string rainPrep: "--"
    property string sunriseTime: "--"
    property string sunsetTime: "--"
    property real uvIndex: 0

    // ==========================================
    // تطبيق نظام الألوان من Theme.qml
    // ==========================================
    readonly property color bgColor: Theme.m3_background
    readonly property color surfaceColor: Theme.m3_surfaceContainer
    readonly property color activeSurfaceColor: Theme.m3_surfaceContainerHigh
    readonly property color textColor: Theme.m3_onSurface
    readonly property color secondaryTextColor: Theme.m3_onSurfaceVariant
    readonly property color accentPrimary: Theme.m3_primary
    readonly property color accentContainer: Theme.m3_primaryContainer
    readonly property color onAccentContainer: Theme.m3_onPrimaryContainer
    readonly property color trackColor: Theme.m3_surfaceVariant

    // دالة مساعدة لتحويل ألوان QML إلى RGBA
    function colorToRgbaString(colorObj, alpha) {
        return "rgba(" + Math.round(colorObj.r * 255) + ", " + 
                         Math.round(colorObj.g * 255) + ", " + 
                         Math.round(colorObj.b * 255) + ", " + alpha + ")";
    }

    ListModel { id: dailyModel }
    ListModel { id: hourlyModel }

    // ==========================================
    // دالة جلب البيانات
    // ==========================================
    function fetchWeather() {
        var lat = 21.4225; 
        var lon = 39.8262;
        var url = "https://api.open-meteo.com/v1/forecast?latitude="+lat+"&longitude="+lon+"&current=temperature_2m,relative_humidity_2m,apparent_temperature,is_day,precipitation,weather_code,cloud_cover,surface_pressure,wind_speed_10m,visibility&hourly=temperature_2m,apparent_temperature,weather_code,wind_speed_10m,relative_humidity_2m,visibility,surface_pressure,cloud_cover,precipitation&daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,uv_index_max&timezone=auto";
        
        var xhr = new XMLHttpRequest();
        xhr.onreadystatechange = function() {
            if (xhr.readyState === XMLHttpRequest.DONE) {
                if (xhr.status === 200) {
                    root.weatherData = JSON.parse(xhr.responseText);
                    
                    dailyModel.clear();
                    var days = ["الأحد", "الإثنين", "الثلاثاء", "الأربعاء", "الخميس", "الجمعة", "السبت"];
                    for(var i=0; i<7; i++) {
                        var dateObj = new Date(root.weatherData.daily.time[i]);
                        var dayName = (i === 0) ? "اليوم" : (i === 1) ? "غداً" : days[dateObj.getDay()];
                        var dInfo = getWeatherCodeInfo(root.weatherData.daily.weather_code[i], 1);
                        
                        dailyModel.append({
                            dayName: dayName,
                            date: dateObj.getDate().toString(),
                            high: Math.round(root.weatherData.daily.temperature_2m_max[i]) + "°",
                            low: Math.round(root.weatherData.daily.temperature_2m_min[i]) + "°",
                            icon: dInfo.icon,
                            isActive: i === 0
                        });
                    }
                    updateSelectedDay(0);
                }
            }
        };
        xhr.open("GET", url);
        xhr.send();
    }

    function updateSelectedDay(dayIndex) {
        if (!root.weatherData) return;
        root.selectedDayIndex = dayIndex;

        for(var i=0; i < dailyModel.count; i++) {
            dailyModel.setProperty(i, "isActive", i === dayIndex);
        }

        root.minTemp = Math.round(root.weatherData.daily.temperature_2m_min[dayIndex]).toString();
        root.maxTemp = Math.round(root.weatherData.daily.temperature_2m_max[dayIndex]).toString();
        root.uvIndex = root.weatherData.daily.uv_index_max[dayIndex] ? root.weatherData.daily.uv_index_max[dayIndex] : 0;
        root.sunriseTime = formatTime(root.weatherData.daily.sunrise[dayIndex]);
        root.sunsetTime = formatTime(root.weatherData.daily.sunset[dayIndex]);

        if (dayIndex === 0) {
            root.currentTemp = Math.round(root.weatherData.current.temperature_2m).toString();
            root.feelsLike = Math.round(root.weatherData.current.apparent_temperature).toString();
            root.humidity = root.weatherData.current.relative_humidity_2m + "%";
            root.windSpeed = Math.round(root.weatherData.current.wind_speed_10m).toString();
            root.pressure = Math.round(root.weatherData.current.surface_pressure).toString();
            root.visibility = (root.weatherData.current.visibility / 1000).toFixed(1);
            root.cloudCover = root.weatherData.current.cloud_cover + "%";
            root.rainPrep = root.weatherData.current.precipitation + " ملم";
            var weatherInfo = getWeatherCodeInfo(root.weatherData.current.weather_code, root.weatherData.current.is_day);
            root.weatherDesc = weatherInfo.desc;
            root.weatherIcon = weatherInfo.icon;
        } else {
            var repHour = (dayIndex * 24) + 14; 
            if (repHour >= root.weatherData.hourly.time.length) repHour = root.weatherData.hourly.time.length - 1; 

            root.currentTemp = Math.round(root.weatherData.hourly.temperature_2m[repHour]).toString();
            root.feelsLike = Math.round(root.weatherData.hourly.apparent_temperature[repHour]).toString();
            root.humidity = root.weatherData.hourly.relative_humidity_2m[repHour] + "%";
            root.windSpeed = Math.round(root.weatherData.hourly.wind_speed_10m[repHour]).toString();
            root.pressure = Math.round(root.weatherData.hourly.surface_pressure[repHour]).toString();
            root.visibility = (root.weatherData.hourly.visibility[repHour] / 1000).toFixed(1);
            root.cloudCover = root.weatherData.hourly.cloud_cover[repHour] + "%";
            root.rainPrep = root.weatherData.hourly.precipitation[repHour] + " ملم";
            var wInfo = getWeatherCodeInfo(root.weatherData.hourly.weather_code[repHour], 1);
            root.weatherDesc = wInfo.desc;
            root.weatherIcon = wInfo.icon;
        }

        hourlyModel.clear();
        var currentHourIdx = new Date().getHours();
        var startHour = (dayIndex === 0) ? currentHourIdx : (dayIndex * 24); 
        var endHour = startHour + 24; 
        
        if (endHour > root.weatherData.hourly.time.length) endHour = root.weatherData.hourly.time.length;

        for(var j = startHour; j < endHour; j++) {
            var hTime = new Date(root.weatherData.hourly.time[j]);
            var hourStr = formatAmPm(hTime.getHours());
            var hIsDay = (hTime.getHours() > 5 && hTime.getHours() < 18) ? 1 : 0;
            var hInfo = getWeatherCodeInfo(root.weatherData.hourly.weather_code[j], hIsDay);
            
            hourlyModel.append({
                time: (dayIndex === 0 && j === currentHourIdx) ? "الآن" : hourStr,
                icon: hInfo.icon,
                temp: Math.round(root.weatherData.hourly.temperature_2m[j]) + "°",
                desc: hInfo.desc,
                feels: Math.round(root.weatherData.hourly.apparent_temperature[j]) + "°",
                wind: Math.round(root.weatherData.hourly.wind_speed_10m[j]).toString()
            });
        }
        
        if (typeof uvCanvas !== "undefined" && uvCanvas.requestPaint) uvCanvas.requestPaint();
    }

    function getWeatherCodeInfo(code, isDay) {
        if(code === 0) return { desc: "سماء صافية", icon: isDay ? "☀️" : "🌙" };
        if(code === 1 || code === 2) return { desc: "غائم جزئياً", icon: isDay ? "⛅" : "☁️" };
        if(code === 3) return { desc: "غائم", icon: "☁️" };
        if(code >= 45 && code <= 48) return { desc: "ضباب", icon: "🌫️" };
        if(code >= 51 && code <= 67) return { desc: "أمطار خفيفة", icon: "🌧️" };
        if(code >= 71 && code <= 77) return { desc: "ثلوج", icon: "❄️" };
        if(code >= 80 && code <= 82) return { desc: "أمطار غزيرة", icon: "🌧️" };
        if(code >= 95) return { desc: "عواصف رعدية", icon: "⛈️" };
        return { desc: "مجهول", icon: "🌤️" };
    }

    function formatTime(isoString) {
        if(!isoString) return "--";
        var d = new Date(isoString);
        var mins = d.getMinutes();
        return formatAmPm(d.getHours()) + ":" + (mins < 10 ? '0' : '') + mins;
    }

    function formatAmPm(hours) {
        var ampm = hours >= 12 ? 'PM' : 'AM';
        hours = hours % 12;
        hours = hours ? hours : 12; 
        return ampm + " " + hours;
    }

    Component.onCompleted: fetchWeather();

    // ==========================================
    // الواجهة الرسومية
    // ==========================================
    Rectangle {
        anchors.fill: parent
        color: bgColor

        ScrollView {
            id: mainScroll
            anchors.fill: parent
            anchors.margins: 20
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

            ColumnLayout {
                width: mainScroll.width
                spacing: 30 

                // 1. القسم العلوي
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 16

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 240 
                        color: surfaceColor
                        radius: 24

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 24
                            spacing: 16

                            RowLayout {
                                Layout.fillWidth: true
                                ColumnLayout {
                                    spacing: 4
                                    Text { 
                                        text: "الطقس في مكة المكرمة"
                                        color: textColor
                                        font.pixelSize: 18
                                        font.bold: true 
                                    }
                                    Text { 
                                        text: root.selectedDayIndex === 0 ? Qt.formatDateTime(new Date(), "hh:mm ap") : dailyModel.get(root.selectedDayIndex).dayName + "، " + dailyModel.get(root.selectedDayIndex).date
                                        color: secondaryTextColor
                                        font.pixelSize: 14 
                                    }
                                }
                                Item { Layout.fillWidth: true }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Item { Layout.fillWidth: true } 
                                
                                ColumnLayout {
                                    Text { 
                                        text: root.weatherDesc
                                        color: textColor
                                        font.pixelSize: 28 
                                    }
                                    Text { 
                                        text: "يبدو كـ " + root.feelsLike + "°"
                                        color: secondaryTextColor
                                        font.pixelSize: 16 
                                    }
                                }
                                Text { 
                                    text: root.currentTemp + "°"
                                    color: textColor
                                    font.pixelSize: 80
                                    font.weight: Font.Light 
                                }
                                Text { 
                                    text: root.weatherIcon
                                    font.pixelSize: 80 
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                text: "ستكون الحرارة الصغرى " + root.minTemp + "° والعظمى " + root.maxTemp + "°."
                                color: textColor
                                font.pixelSize: 15
                                wrapMode: Text.WordWrap
                                horizontalAlignment: Text.AlignRight
                            }
                        }
                    }

                    // بطائق التفاصيل المصغرة
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 16

                        Repeater {
                            model: [
                                { title: "الرياح", val: root.windSpeed + " كم/س", icon: "🎐" }, 
                                { title: "الرطوبة", val: root.humidity, icon: "💧" },
                                { title: "الرؤية", val: root.visibility + " كم", icon: "👁️" }, 
                                { title: "الضغط", val: root.pressure, icon: "⏱️" },
                                { title: "الغطاء السحابي", val: root.cloudCover, icon: "☁️" }
                            ]
                            
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 100
                                color: surfaceColor
                                radius: 20

                                ColumnLayout {
                                    anchors.centerIn: parent
                                    spacing: 8
                                    Text { 
                                        text: modelData.icon + " " + modelData.title
                                        color: secondaryTextColor
                                        font.pixelSize: 14
                                        Layout.alignment: Qt.AlignHCenter 
                                    }
                                    Text { 
                                        text: modelData.val
                                        color: textColor
                                        font.pixelSize: 16
                                        font.bold: true
                                        Layout.alignment: Qt.AlignHCenter 
                                    }
                                }
                            }
                        }
                    }
                }

                // 2. شريط التوقعات
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 16

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 24
                        Text { text: "كل ساعة"; color: textColor; font.pixelSize: 18; font.bold: true }
                        Rectangle { 
                            width: 100
                            height: 35
                            radius: 18
                            color: accentContainer
                            Text { 
                                text: "نظرة عامة"
                                color: onAccentContainer
                                font.pixelSize: 14
                                font.bold: true
                                anchors.centerIn: parent 
                            } 
                        }
                        Item { Layout.fillWidth: true }
                    }

                    // شريط الأيام
                    ListView {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 110
                        orientation: ListView.Horizontal
                        spacing: 12
                        clip: true
                        model: dailyModel 
                        delegate: Item {
                            width: 100
                            height: 110
                            
                            Rectangle {
                                anchors.fill: parent
                                color: isActive ? activeSurfaceColor : surfaceColor
                                radius: 16
                                
                                Text { 
                                    text: dayName
                                    color: textColor
                                    font.pixelSize: 14
                                    anchors.top: parent.top
                                    anchors.right: parent.right
                                    anchors.margins: 12 
                                }
                                Text { 
                                    text: date
                                    color: textColor
                                    font.pixelSize: 14
                                    anchors.top: parent.top
                                    anchors.left: parent.left
                                    anchors.margins: 12
                                    font.bold: true 
                                }
                                Text { 
                                    text: icon
                                    font.pixelSize: 32
                                    anchors.centerIn: parent 
                                }
                                Text { 
                                    text: high
                                    color: textColor
                                    font.pixelSize: 14
                                    font.bold: true
                                    anchors.bottom: parent.bottom
                                    anchors.right: parent.right
                                    anchors.margins: 12 
                                }
                                Text { 
                                    text: low
                                    color: secondaryTextColor
                                    font.pixelSize: 14
                                    anchors.bottom: parent.bottom
                                    anchors.left: parent.left
                                    anchors.margins: 12 
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    root.updateSelectedDay(index);
                                }
                            }
                        }
                    }

                    // شريط الساعات
                    ListView {
                        id: hourlyList
                        Layout.fillWidth: true
                        Layout.preferredHeight: 220
                        orientation: ListView.Horizontal
                        spacing: 12
                        clip: true
                        model: hourlyModel 
                        delegate: Rectangle {
                            width: 130
                            height: 220
                            color: surfaceColor
                            radius: 20
                            
                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: 8
                                Text { 
                                    text: time
                                    color: textColor
                                    font.pixelSize: 14
                                    Layout.alignment: Qt.AlignHCenter 
                                }
                                Text { 
                                    text: icon
                                    font.pixelSize: 36
                                    Layout.alignment: Qt.AlignHCenter
                                    Layout.topMargin: 10
                                    Layout.bottomMargin: 10 
                                }
                                Text { 
                                    text: temp
                                    color: textColor
                                    font.pixelSize: 24
                                    font.bold: true
                                    Layout.alignment: Qt.AlignHCenter 
                                }
                                Text { 
                                    text: desc
                                    color: secondaryTextColor
                                    font.pixelSize: 12
                                    Layout.alignment: Qt.AlignHCenter 
                                }
                                Item { Layout.preferredHeight: 10 }
                                RowLayout { 
                                    Layout.alignment: Qt.AlignHCenter
                                    spacing: 4
                                    Text { text: "🌡️"; font.pixelSize: 12 }
                                    Text { 
                                        text: feels
                                        color: secondaryTextColor
                                        font.pixelSize: 14 
                                    } 
                                }
                                RowLayout { 
                                    Layout.alignment: Qt.AlignHCenter
                                    spacing: 4
                                    Text { text: "🎐"; font.pixelSize: 12 }
                                    Text { 
                                        text: wind + " كم/س"
                                        color: secondaryTextColor
                                        font.pixelSize: 12 
                                    } 
                                }
                            }
                        }
                        onModelChanged: hourlyList.positionViewAtBeginning()
                    }
                }

                // 3. شبكة التفاصيل (Grid)
                GridLayout {
                    Layout.fillWidth: true
                    columns: 4 
                    columnSpacing: 16
                    rowSpacing: 16

                    component GridCard: Rectangle {
                        property string title: ""
                        Layout.fillWidth: true
                        Layout.preferredHeight: 220
                        color: surfaceColor
                        radius: 24
                        Text { 
                            text: parent.title
                            color: secondaryTextColor
                            font.pixelSize: 14
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.margins: 16 
                        }
                    }

                    GridCard { 
                        title: "درجة الحرارة" 
                        Text { 
                            text: root.currentTemp + "°"
                            color: textColor
                            font.pixelSize: 40
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.margins: 20 
                        }
                        Canvas {
                            anchors.bottom: parent.bottom
                            anchors.left: parent.left
                            anchors.right: parent.right
                            height: 100
                            onPaint: {
                                var ctx = getContext("2d");
                                var grad = ctx.createLinearGradient(0, 0, 0, height);
                                grad.addColorStop(0, colorToRgbaString(accentPrimary, 0.4)); 
                                grad.addColorStop(1, colorToRgbaString(accentPrimary, 0.0));
                                ctx.beginPath(); 
                                ctx.moveTo(0, 50); 
                                ctx.bezierCurveTo(width*0.3, 50, width*0.6, 80, width, 20);
                                ctx.lineTo(width, height); 
                                ctx.lineTo(0, height); 
                                ctx.closePath();
                                ctx.fillStyle = grad; 
                                ctx.fill();
                                ctx.beginPath(); 
                                ctx.moveTo(0, 50); 
                                ctx.bezierCurveTo(width*0.3, 50, width*0.6, 80, width, 20);
                                ctx.lineWidth = 3; 
                                ctx.strokeStyle = accentPrimary; 
                                ctx.stroke();
                                ctx.beginPath(); 
                                ctx.arc(width*0.2, 53, 5, 0, 2*Math.PI); 
                                ctx.fillStyle = textColor; 
                                ctx.fill(); 
                                ctx.lineWidth = 2; 
                                ctx.stroke();
                            }
                        }
                    }

                    GridCard { 
                        title: "يبدو" 
                        ColumnLayout { 
                            anchors.centerIn: parent
                            Text { 
                                text: root.feelsLike + "°"
                                color: textColor
                                font.pixelSize: 40
                                font.bold: true
                                Layout.alignment: Qt.AlignHCenter 
                            } 
                            Text { 
                                text: "العامل الرئيسي: رياح"
                                color: secondaryTextColor
                                Layout.alignment: Qt.AlignHCenter 
                            } 
                        }
                    }

                    GridCard { 
                        title: "غطاء سحابي" 
                        ColumnLayout { 
                            anchors.centerIn: parent
                            Text { 
                                text: "☁️"
                                font.pixelSize: 50
                                Layout.alignment: Qt.AlignHCenter 
                            } 
                            Text { 
                                text: root.cloudCover
                                color: textColor
                                font.pixelSize: 24
                                horizontalAlignment: Text.AlignHCenter
                                Layout.alignment: Qt.AlignHCenter 
                            } 
                        }
                    }

                    GridCard { 
                        title: "هطول الأمطار/ الثلوج" 
                        ColumnLayout { 
                            anchors.centerIn: parent
                            Rectangle { 
                                width: 90
                                height: 90
                                radius: 45
                                color: trackColor
                                Text { 
                                    text: root.rainPrep
                                    color: textColor
                                    font.pixelSize: 22
                                    anchors.centerIn: parent 
                                } 
                            } 
                        }
                    }

                    GridCard { 
                        title: "الرياح" 
                        ColumnLayout { 
                            anchors.centerIn: parent
                            Text { 
                                text: root.windSpeed + " كم/س"
                                color: textColor
                                font.pixelSize: 30
                                font.bold: true
                                Layout.alignment: Qt.AlignHCenter 
                            } 
                        }
                    }

                    // ==================================================
                    // بطاقة الرطوبة المحسنة (مطابقة للصورة)
                    // ==================================================
                    GridCard { 
                        title: "الرطوبة" 
                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 24
                            spacing: 20
                            Layout.alignment: Qt.AlignVCenter

                            // النصوص (على اليمين)
                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                Text { 
                                    text: root.humidity
                                    color: textColor
                                    font.pixelSize: 42
                                    font.bold: true 
                                }
                                Text { 
                                    text: "درجة التكثف 16°" // نص ثابت للمحاكاة
                                    color: secondaryTextColor
                                    font.pixelSize: 14
                                }
                            }
                            
                            // الشريط العمودي (على اليسار)
                            Rectangle {
                                Layout.preferredWidth: 12
                                Layout.fillHeight: true
                                radius: width/2
                                color: trackColor
                                clip: true // لضمان قص الجزء الممتلئ داخل الحدود الدائرية

                                // الجزء الممتلئ
                                Rectangle {
                                    id: fillRect
                                    width: parent.width
                                    // حساب الارتفاع بناءً على النسبة المئوية (إزالة علامة %)
                                    height: parent.height * (parseInt(root.humidity) / 100.0) || 0
                                    anchors.bottom: parent.bottom
                                    color: accentPrimary
                                    radius: width/2

                                    // حركة ناعمة عند تغير القيمة
                                    Behavior on height { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }

                                    // المؤشر الدائري (النقطة)
                                    Rectangle {
                                        width: 18
                                        height: 18
                                        radius: 9
                                        color: textColor // أبيض
                                        border.color: accentPrimary
                                        border.width: 3
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        // يتبع رأس الشريط الممتلئ
                                        anchors.verticalCenter: parent.top
                                    }
                                }
                            }
                        }
                    }

                    GridCard { 
                        title: "أشعة فوق البنفسجية" 
                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 4
                            Canvas {
                                id: uvCanvas
                                width: 120
                                height: 120
                                Layout.alignment: Qt.AlignHCenter
                                onPaint: {
                                    var ctx = getContext("2d"); 
                                    var cx = width/2, cy = height/2, r = 50;
                                    var colors = ["#66bb6a", "#ffee58", "#ffa726", "#ef5350", "#ab47bc"];
                                    var start = 135*Math.PI/180, span = 270*Math.PI/180 / 5;
                                    ctx.clearRect(0, 0, width, height); 
                                    ctx.lineWidth = 8;
                                    for(var i=0; i<5; i++) { 
                                        ctx.beginPath(); 
                                        ctx.lineCap = (i===0||i===4)?"round":"butt"; 
                                        ctx.arc(cx, cy, r, start+i*span, start+(i+1)*span); 
                                        ctx.strokeStyle = colors[i]; 
                                        ctx.stroke(); 
                                    }
                                    var percentage = Math.min(root.uvIndex / 11.0, 1.0);
                                    var pAngle = 135*Math.PI/180 + (270*Math.PI/180) * percentage;
                                    ctx.beginPath(); 
                                    ctx.arc(cx+r*Math.cos(pAngle), cy+r*Math.sin(pAngle), 5, 0, 2*Math.PI); 
                                    ctx.fillStyle = textColor; 
                                    ctx.fill(); 
                                    ctx.lineWidth=2; 
                                    ctx.strokeStyle="#ffa726"; 
                                    ctx.stroke();
                                }
                                Text { 
                                    text: root.uvIndex
                                    color: textColor
                                    font.pixelSize: 30
                                    font.bold: true
                                    anchors.centerIn: parent 
                                }
                            }
                        }
                    }

                    GridCard { 
                        title: "مؤشر جودة الهواء (AQI)" 
                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 4
                            Canvas {
                                width: 120
                                height: 120
                                Layout.alignment: Qt.AlignHCenter
                                onPaint: {
                                    var ctx = getContext("2d"); 
                                    var cx = width/2, cy = height/2, r = 50;
                                    var start = 135*Math.PI/180, end = 405*Math.PI/180;
                                    var progress = start + (end-start)*(86/300);
                                    ctx.lineWidth = 8; 
                                    ctx.lineCap = "round";
                                    ctx.beginPath(); 
                                    ctx.arc(cx, cy, r, start, end); 
                                    ctx.strokeStyle = trackColor; 
                                    ctx.stroke();
                                    ctx.beginPath(); 
                                    ctx.arc(cx, cy, r, start, progress); 
                                    ctx.strokeStyle = accentPrimary; 
                                    ctx.stroke();
                                    ctx.beginPath(); 
                                    ctx.arc(cx+r*Math.cos(progress), cy+r*Math.sin(progress), 5, 0, 2*Math.PI); 
                                    ctx.fillStyle = textColor; 
                                    ctx.fill();
                                }
                                Text { 
                                    text: "86"
                                    color: textColor
                                    font.pixelSize: 30
                                    font.bold: true
                                    anchors.centerIn: parent 
                                }
                            }
                        }
                    }

                    GridCard { 
                        title: "إمكانية الرؤية" 
                        ColumnLayout { 
                            anchors.centerIn: parent
                            Text { 
                                text: root.visibility + " كم"
                                color: textColor
                                font.pixelSize: 24
                                font.bold: true
                                Layout.alignment: Qt.AlignHCenter
                                Layout.topMargin: 10 
                            } 
                        }
                    }

                    GridCard { 
                        title: "الضغط" 
                        ColumnLayout { 
                            anchors.centerIn: parent
                            Text { 
                                text: root.pressure + " مليبار"
                                color: textColor
                                font.pixelSize: 30
                                font.bold: true
                                Layout.alignment: Qt.AlignHCenter 
                            } 
                        }
                    }

                    GridCard { 
                        title: "الشمس" 
                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 8
                            Text { 
                                text: "شروق: " + root.sunriseTime
                                color: Theme.m3_tertiary
                                font.pixelSize: 18
                                font.bold: true
                                Layout.alignment: Qt.AlignHCenter 
                            }
                            Text { 
                                text: "غروب: " + root.sunsetTime
                                color: Theme.m3_primary
                                font.pixelSize: 18
                                font.bold: true
                                Layout.alignment: Qt.AlignHCenter 
                            }
                        }
                    }

                    GridCard { 
                        title: "قمر" 
                        Canvas {
                            anchors.fill: parent
                            anchors.margins: 20
                            anchors.topMargin: 50
                            onPaint: {
                                var ctx = getContext("2d");
                                ctx.beginPath(); 
                                ctx.moveTo(0, 100); 
                                ctx.lineTo(width, 100); 
                                ctx.lineWidth = 2; 
                                ctx.strokeStyle = trackColor; 
                                ctx.stroke();
                                ctx.beginPath(); 
                                ctx.moveTo(20, 100); 
                                ctx.quadraticCurveTo(width/2, 10, width-20, 100); 
                                ctx.lineWidth = 4; 
                                ctx.strokeStyle = Theme.m3_secondary; 
                                ctx.stroke();
                                ctx.beginPath(); 
                                ctx.arc(width*0.75, 40, 8, 0, 2*Math.PI); 
                                ctx.fillStyle = textColor; 
                                ctx.fill();
                            }
                            Text { 
                                text: "طلوع\n10:31 AM"
                                color: secondaryTextColor
                                font.pixelSize: 11
                                horizontalAlignment: Text.AlignHCenter
                                anchors.bottom: parent.bottom
                                anchors.left: parent.left
                                anchors.leftMargin: 10 
                            }
                            Text { 
                                text: "أفول\n12:25 AM"
                                color: secondaryTextColor
                                font.pixelSize: 11
                                horizontalAlignment: Text.AlignHCenter
                                anchors.bottom: parent.bottom
                                anchors.right: parent.right
                                anchors.rightMargin: 10 
                            }
                        }
                    }

                    GridCard { 
                        title: "طور القمر" 
                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 12
                            
                            // رسم القمر بشكل واقعي باستخدام Canvas
                            Canvas {
                                width: 80
                                height: 80
                                Layout.alignment: Qt.AlignHCenter
                                onPaint: {
                                    var ctx = getContext("2d");
                                    ctx.clearRect(0, 0, width, height);

                                    // 1. الدائرة الخلفية (الجزء المظلم من القمر)
                                    ctx.beginPath();
                                    ctx.arc(40, 40, 40, 0, 2 * Math.PI);
                                    ctx.fillStyle = trackColor; // أو Theme.m3_surfaceVariant
                                    ctx.fill();

                                    // 2. الجزء المضيء (الهلال بنسبة 37%)
                                    ctx.beginPath();
                                    // رسم القوس الخارجي للنصف الأيمن
                                    ctx.arc(40, 40, 40, -Math.PI/2, Math.PI/2, false);
                                    // رسم خط الظل المنحني للعودة للقمة (هذا ما يصنع شكل الهلال)
                                    ctx.bezierCurveTo(55, 80, 55, 0, 40, 0); 
                                    ctx.fillStyle = Theme.m3_secondary;
                                    ctx.fill();
                                }
                            }
                            
                            Text { 
                                text: "37%"
                                color: textColor
                                font.pixelSize: 24
                                font.bold: true
                                Layout.alignment: Qt.AlignHCenter 
                            }
                        }
                    }
                }
            }
        }
    }
}