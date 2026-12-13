import QtQuick 2.15

Item {
    id: root
    width: 140
    height: 140

    property int value: 7
    property int maxValue: 12 // مقياس UV عادة يصل لـ 11+
    property color knobColor: "#ffffff"

    Canvas {
        id: canvas
        anchors.fill: parent
        onPaint: {
            var ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);

            var centerX = width / 2;
            var centerY = height / 2;
            var radius = Math.min(width, height) / 2 - 15;
            
            var startAngle = 135 * Math.PI / 180;
            var totalSpan = 270 * Math.PI / 180; 
            
            // تعريف ألوان مقياس UV وأوزانها النسبية
            var segments = [
                { weight: 3, color: "#66bb6a" }, // 0-2 منخفض (أخضر)
                { weight: 3, color: "#ffee58" }, // 3-5 معتدل (أصفر)
                { weight: 2, color: "#ffa726" }, // 6-7 مرتفع (برتقالي)
                { weight: 3, color: "#ef5350" }, // 8-10 عالي جداً (أحمر)
                { weight: 1, color: "#ab47bc" }  // 11+ شديد (بنفسجي)
            ];
            
            var currentAngle = startAngle;
            var totalWeight = 12; // مجموع الأوزان
            
            ctx.lineWidth = 6;

            // 1. رسم الأقسام الملونة
            for (var i = 0; i < segments.length; i++) {
                var segmentSpan = (segments[i].weight / totalWeight) * totalSpan;
                var endAngle = currentAngle + segmentSpan;
                
                ctx.beginPath();
                // جعل نهايات القوس دائرية للأطراف فقط
                ctx.lineCap = (i === 0 || i === segments.length - 1) ? "round" : "butt"; 
                
                ctx.arc(centerX, centerY, radius, currentAngle, endAngle, false);
                ctx.strokeStyle = segments[i].color;
                ctx.stroke();
                
                currentAngle = endAngle;
            }
            
            // 2. رسم المؤشر الدائري (Knob)
            var percentage = Math.min(root.value / root.maxValue, 1.0);
            var knobAngle = startAngle + totalSpan * percentage;
            
            var knobX = centerX + radius * Math.cos(knobAngle);
            var knobY = centerY + radius * Math.sin(knobAngle);
            
            ctx.beginPath();
            ctx.arc(knobX, knobY, 5, 0, 2 * Math.PI, false);
            ctx.fillStyle = root.knobColor;
            ctx.fill();
            
            // تحديد لون إطار النقطة بناءً على القيمة الحالية ليتناسق مع اللون الذي تقف عليه
            ctx.lineWidth = 2;
            ctx.strokeStyle = "#ffa726"; // يمكنك برمجتها لتتغير حسب القيمة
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