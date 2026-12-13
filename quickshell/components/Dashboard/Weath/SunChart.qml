import QtQuick 2.15
import QtQuick.Layouts 1.15

Item {
    id: root
    width: 260
    height: 160

    // خصائص يمكنك تمريرها ديناميكياً
    property real progress: 0.65 // نسبة الوقت المنقضي من النهار (0.0 = شروق، 1.0 = غروب)
    property string sunriseTime: "6:49 AM"
    property string sunsetTime: "6:24 PM"
    property string dayDuration: "11 س 34 د"

    Canvas {
        id: canvas
        anchors.fill: parent
        onPaint: {
            var ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);

            // إحداثيات النقاط الرئيسية
            var startX = 30;           // نقطة الشروق (X)
            var startY = 110;          // خط الأفق (Y)
            var endX = width - 30;     // نقطة الغروب (X)
            var endY = 110;            // خط الأفق (Y)
            var cpX = width / 2;       // نقطة التحكم في المنتصف (X)
            var cpY = 10;              // أقصى ارتفاع للمنحنى (Y)

            // 1. رسم خط الأفق (الخط المستقيم الأساسي)
            ctx.beginPath();
            ctx.moveTo(0, startY);
            ctx.lineTo(width, startY);
            ctx.lineWidth = 2;
            ctx.strokeStyle = "#323954"; // لون الخلفية الداكن
            ctx.stroke();

            // 2. إنشاء التدرج اللوني للمسار (من البنفسجي للوردي)
            var gradient = ctx.createLinearGradient(startX, startY, endX, startY);
            gradient.addColorStop(0.0, "#7e57c2"); // بنفسجي عند الشروق
            gradient.addColorStop(0.5, "#ec407a"); // وردي في المنتصف
            gradient.addColorStop(1.0, "#ab47bc"); // بنفسجي عند الغروب

            // 3. رسم منحنى مسار الشمس
            ctx.beginPath();
            ctx.moveTo(startX, startY);
            ctx.quadraticCurveTo(cpX, cpY, endX, endY);
            ctx.lineWidth = 4;
            ctx.strokeStyle = gradient;
            ctx.stroke();

            // 4. رسم نقاط الشروق والغروب البيضاء الصغيرة
            ctx.beginPath();
            ctx.arc(startX, startY, 4, 0, 2 * Math.PI); // نقطة الشروق
            ctx.fillStyle = "#ffffff";
            ctx.fill();
            
            ctx.beginPath();
            ctx.arc(endX, endY, 4, 0, 2 * Math.PI); // نقطة الغروب
            ctx.fill();

            // 5. حساب موقع الشمس الحالي باستخدام معادلة بيزيه التربيعية
            var t = root.progress;
            var sunX = Math.pow(1 - t, 2) * startX + 2 * (1 - t) * t * cpX + Math.pow(t, 2) * endX;
            var sunY = Math.pow(1 - t, 2) * startY + 2 * (1 - t) * t * cpY + Math.pow(t, 2) * endY;

            // 6. رسم أيقونة/دائرة الشمس في الموقع المحسوب
            ctx.beginPath();
            ctx.arc(sunX, sunY, 8, 0, 2 * Math.PI);
            ctx.fillStyle = "#ffffff";
            ctx.fill();
            ctx.lineWidth = 3;
            ctx.strokeStyle = "#ffffff";
            ctx.stroke();
            
            // إضافة مركز داخلي للشمس لإعطاء مظهر الأيقونة (اختياري)
            ctx.beginPath();
            ctx.arc(sunX, sunY, 3, 0, 2 * Math.PI);
            ctx.fillStyle = "#7e57c2"; // تلوين المركز بلون متناسق
            ctx.fill();
        }
    }

    // النصوص التوضيحية
    Text {
        text: "شروق\n" + root.sunriseTime
        color: "#ffffff"
        font.pixelSize: 12
        horizontalAlignment: Text.AlignHCenter
        anchors.top: parent.top
        anchors.topMargin: 120
        anchors.horizontalCenter: parent.left
        anchors.horizontalCenterOffset: 30 // محاذاة مع نقطة البداية startX
    }

    Text {
        text: "غروب\n" + root.sunsetTime
        color: "#ffffff"
        font.pixelSize: 12
        horizontalAlignment: Text.AlignHCenter
        anchors.top: parent.top
        anchors.topMargin: 120
        anchors.horizontalCenter: parent.right
        anchors.horizontalCenterOffset: -30 // محاذاة مع نقطة النهاية endX
    }

    Text {
        text: root.dayDuration
        color: "#9ba1b8" // لون ثانوي
        font.pixelSize: 12
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.top
        anchors.bottomMargin: -60 // محاذاة أسفل أعلى نقطة في المنحنى
    }
}