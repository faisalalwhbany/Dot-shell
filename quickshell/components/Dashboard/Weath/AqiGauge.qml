import QtQuick 2.15

Item {
    id: root
    width: 140
    height: 140

    // الخصائص التي يمكنك تغييرها ديناميكياً
    property int value: 86
    property int maxValue: 300 // الحد الأقصى التقريبي لجودة الهواء
    property color trackColor: "#323954"
    property color progressColor: "#ffca28" // لون أصفر/برتقالي للمعتدل
    property color knobColor: "#ffffff"

    Canvas {
        id: canvas
        anchors.fill: parent
        // إعادة الرسم عند تغير القيمة
        onPaint: {
            var ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);

            var centerX = width / 2;
            var centerY = height / 2;
            var radius = Math.min(width, height) / 2 - 15; // ترك مساحة للحدود
            
            // الزوايا في Canvas تحسب بالراديان (الصفر يقع في اتجاه الساعة 3)
            // نبدأ من زاوية 135 درجة وننتهي عند 45 درجة (405 درجة لتكملة الدورة)
            var startAngle = 135 * Math.PI / 180;
            var endAngleRad = 405 * Math.PI / 180; 
            
            // 1. رسم المسار الخلفي (Track)
            ctx.beginPath();
            ctx.arc(centerX, centerY, radius, startAngle, endAngleRad, false);
            ctx.lineWidth = 6;
            ctx.strokeStyle = root.trackColor;
            ctx.lineCap = "round"; // زوايا دائرية لخط الرسم
            ctx.stroke();

            // 2. رسم مسار التقدم (Progress)
            var percentage = Math.min(root.value / root.maxValue, 1.0);
            var progressAngle = startAngle + (endAngleRad - startAngle) * percentage;
            
            ctx.beginPath();
            ctx.arc(centerX, centerY, radius, startAngle, progressAngle, false);
            ctx.lineWidth = 6;
            ctx.strokeStyle = root.progressColor;
            ctx.lineCap = "round";
            ctx.stroke();

            // 3. رسم المؤشر الدائري (Knob) في نهاية مسار التقدم
            var knobX = centerX + radius * Math.cos(progressAngle);
            var knobY = centerY + radius * Math.sin(progressAngle);
            
            ctx.beginPath();
            ctx.arc(knobX, knobY, 5, 0, 2 * Math.PI, false);
            ctx.fillStyle = root.knobColor;
            ctx.fill();
            ctx.lineWidth = 2;
            ctx.strokeStyle = root.progressColor;
            ctx.stroke();
        }
    }
    
    // النص في منتصف العداد
    Text {
        text: root.value
        anchors.centerIn: parent
        color: "#ffffff"
        font.pixelSize: 36
        font.bold: true
    }
}