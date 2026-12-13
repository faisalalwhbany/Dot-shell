// MaterialSymbol.qml
// مكون موحّد لأيقونات Google Material Symbols (Variable Font)

import QtQuick
import qs.themes 1.0

Text {
    id: root

    // ==========================================
    // 1. الخصائص الأساسية (Core Properties)
    // ==========================================
    property string icon: ""
    property real size: 20
    property bool filled: false
    
    // أوزان خط الأيقونة: 100 إلى 700، الافتراضي 400
    property int iconWeight: 400
    
    // التدرج البصري (Grade): من -25 إلى 200
    property int grade: 0

    // تفعيل حركة القفزة المرنة عند تغير اسم الأيقونة
    property bool animateChange: false

    // نوع عائلة الخط: "Rounded" أو "Outlined" أو "Sharp"
    property string variant: "Rounded"

    // ==========================================
    // 2. الربط مع النص والسمات (Bindings & Theme)
    // ==========================================
    text: root.icon
    color: Theme.m3_onSurface ?? "#FFFFFF"

    font.family: "Material Symbols " + root.variant
    font.pixelSize: root.size
    font.weight: root.iconWeight
    
    font.variableAxes: ({
        "FILL": root.filled ? 1.0 : 0.0,
        "wght": root.iconWeight,
        "GRAD": root.grade,
        "opsz": Math.max(20, Math.min(48, root.size))
    })

    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    renderType: Text.CurveRendering

    // استخدام width و height مباشرة لأن implicitWidth/Height للقراءة فقط في Text
    width: root.size
    height: root.size

    // ==========================================
    // 3. الانتقالات الحركية (Expressive Transitions)
    // ==========================================
    Behavior on color {
        ColorAnimation { duration: 220; easing.type: Easing.OutQuad }
    }

    onIconChanged: {
        if (root.animateChange && root.visible) {
            bounceAnim.restart()
        }
    }

    SequentialAnimation {
        id: bounceAnim
        NumberAnimation {
            target: root
            property: "scale"
            to: 0.75
            duration: 80
            easing.type: Easing.InQuad
        }
        NumberAnimation {
            target: root
            property: "scale"
            to: 1.0
            duration: 280
            easing.type: Easing.OutBack
        }
    }
}