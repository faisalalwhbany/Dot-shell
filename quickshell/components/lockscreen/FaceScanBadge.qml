// components/lockscreen/FaceScanBadge.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import qs.themes 1.0

Rectangle {
    id: badge

    required property var context
    property bool compact: false

    // الحالات المدعومة: "hidden" | "scanning" | "success" | "failed" | "paused"
    readonly property string stateMode: {
        if (!context.faceEnabled) return "hidden"
        if (context.unlockSuccess) return "success"
        if (context.faceScanning) return "scanning"
        if (context.faceFailedExhausted) return "failed"
        if (context.faceStopped && !context.unlockInProgress) return "paused"
        return "hidden"
    }

    readonly property bool isVisible: stateMode !== "hidden"

    // لوحة الألوان الديناميكية حسب الحالة
    readonly property color fillColor: {
        switch (stateMode) {
            case "scanning": return Qt.alpha(Theme.m3_tertiaryContainer, 0.82)
            case "success":  return Theme.m3_primary
            case "failed":   return Qt.alpha(Theme.m3_errorContainer, 0.85)
            case "paused":   return Qt.alpha(Theme.m3_surfaceContainerHigh, 0.78)
            default:         return Qt.alpha(Theme.m3_surfaceContainerHigh, 0.78)
        }
    }

    readonly property color strokeColor: {
        switch (stateMode) {
            case "scanning": return Qt.alpha(Theme.m3_tertiary, 0.80)
            case "success":  return Theme.m3_primary
            case "failed":   return Qt.alpha(Theme.m3_error, 0.75)
            case "paused":   return Qt.alpha(Theme.m3_outlineVariant, 0.55)
            default:         return Qt.alpha(Theme.m3_outlineVariant, 0.35)
        }
    }

    readonly property color accentColor: {
        switch (stateMode) {
            case "scanning": return Theme.m3_tertiary
            case "success":  return Theme.m3_onPrimary
            case "failed":   return Theme.m3_error
            case "paused":   return Theme.m3_onSurfaceVariant
            default:         return Theme.m3_primary
        }
    }

    readonly property color labelColor: {
        switch (stateMode) {
            case "scanning": return Theme.m3_onTertiaryContainer
            case "success":  return Theme.m3_onPrimary
            case "failed":   return Theme.m3_onErrorContainer
            case "paused":   return Theme.m3_onSurface
            default:         return Theme.m3_onSurface
        }
    }

    visible: isVisible || opacity > 0.01
    opacity: isVisible ? 1.0 : 0.0
    scale: badgeMouse.containsPress ? 0.94 : (isVisible ? (badgeMouse.containsMouse ? 1.025 : 1.0) : 0.80)

    implicitHeight: compact ? 44 : 52
    implicitWidth: contentRow.implicitWidth + (compact ? 28 : 36)
    radius: badgeMouse.containsPress ? 14 : (stateMode === "success" ? 18 : (compact ? 22 : 26))

    color: badgeMouse.containsMouse ? Qt.tint(fillColor, Qt.alpha(accentColor, 0.12)) : fillColor
    border.width: stateMode === "scanning" || badgeMouse.containsMouse ? 1.5 : 1
    border.color: strokeColor

    Behavior on implicitWidth { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 1.14 } }
    Behavior on implicitHeight{ NumberAnimation { duration: 280; easing.type: Easing.OutBack } }
    Behavior on radius        { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.35 } }
    Behavior on opacity       { NumberAnimation { duration: 200 } }
    Behavior on scale         { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.35 } }
    Behavior on color         { ColorAnimation { duration: 200 } }
    Behavior on border.color  { ColorAnimation { duration: 200 } }

    // ظل ناعم لإبراز الكبسولة فوق الخلفية الضبابية
    layer.enabled: true
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowBlur: 0.85
        shadowVerticalOffset: 8
        shadowColor: Qt.rgba(0, 0, 0, 0.32)
    }

    // إطار داخلي زجاجي رفيع (Glass Rim Highlight)
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1.5
        radius: Math.max(0, parent.radius - 1.5)
        color: "transparent"
        border.width: 1
        border.color: Qt.alpha(Theme.m3_onSurface, badge.stateMode === "success" ? 0.18 : 0.08)
    }

    // اهتزاز أفقي معزول عند فشل التعرف
    transform: Translate {
        id: shakeTranslate
        x: 0
    }

    SequentialAnimation {
        running: badge.stateMode === "failed"
        NumberAnimation { target: shakeTranslate; property: "x"; to: 7;  duration: 42; easing.type: Easing.OutQuad }
        NumberAnimation { target: shakeTranslate; property: "x"; to: -7; duration: 42; easing.type: Easing.OutQuad }
        NumberAnimation { target: shakeTranslate; property: "x"; to: 5;  duration: 38; easing.type: Easing.OutQuad }
        NumberAnimation { target: shakeTranslate; property: "x"; to: -5; duration: 38; easing.type: Easing.OutQuad }
        NumberAnimation { target: shakeTranslate; property: "x"; to: 0;  duration: 55; easing.type: Easing.OutBack }
    }

    RowLayout {
        id: contentRow
        anchors.centerIn: parent
        spacing: badge.compact ? 10 : 12

        // =================================================================
        // 1. حاوية المستشعر البيومتري المعزولة (Biometric Sensor Orb)
        // =================================================================
        Item {
            id: scannerOrb
            width: badge.compact ? 30 : 36
            height: badge.compact ? 30 : 36

            // أ) موجة رادار متوسعة (معزولة داخل أبعاد الحاوية)
            Rectangle {
                id: pulseWave
                anchors.centerIn: parent
                width: parent.width
                height: parent.height
                radius: width / 2
                color: "transparent"
                border.width: 1.5
                border.color: Theme.m3_tertiary
                visible: badge.stateMode === "scanning"
                opacity: 0
                scale: 0.85

                ParallelAnimation {
                    running: badge.stateMode === "scanning"
                    loops: Animation.Infinite
                    NumberAnimation { target: pulseWave; property: "scale";   from: 0.85; to: 1.36; duration: 1400; easing.type: Easing.OutCubic }
                    NumberAnimation { target: pulseWave; property: "opacity"; from: 0.75; to: 0.0;  duration: 1400; easing.type: Easing.OutCubic }
                }
            }

            // ب) قوس الرادار الدوار (Sweeping Arc) عبر Canvas عالي الدقة
            Canvas {
                id: radarArc
                anchors.fill: parent
                anchors.margins: -2
                visible: badge.stateMode === "scanning" || badge.stateMode === "success"
                antialiasing: true

                property color arcColor: badge.accentColor
                onArcColorChanged: requestPaint()
                onVisibleChanged: if (visible) requestPaint()

                RotationAnimation on rotation {
                    running: badge.stateMode === "scanning"
                    loops: Animation.Infinite
                    from: 0
                    to: 360
                    duration: 1350
                    easing.type: Easing.Linear
                }

                onPaint: {
                    const ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)
                    const cx = width / 2
                    const cy = height / 2
                    const r = Math.min(cx, cy) - 2

                    ctx.lineWidth = 2.2
                    ctx.lineCap = "round"

                    if (badge.stateMode === "success") {
                        ctx.strokeStyle = arcColor
                        ctx.beginPath()
                        ctx.arc(cx, cy, r, 0, Math.PI * 2)
                        ctx.stroke()
                    } else {
                        // رسم قوسين متقابلين لمظهر رادار احترافي
                        ctx.strokeStyle = arcColor
                        ctx.beginPath()
                        ctx.arc(cx, cy, r, -Math.PI * 0.35, Math.PI * 0.25)
                        ctx.stroke()

                        ctx.globalAlpha = 0.45
                        ctx.beginPath()
                        ctx.arc(cx, cy, r, Math.PI * 0.65, Math.PI * 1.15)
                        ctx.stroke()
                        ctx.globalAlpha = 1.0
                    }
                }
            }

            // ج) الدائرة/الـ Squircle الداخلية للأيقونة
            Rectangle {
                id: iconContainer
                anchors.fill: parent
                anchors.margins: 2
                radius: badge.stateMode === "success" ? 11 : width / 2
                color: {
                    switch (badge.stateMode) {
                        case "scanning": return Qt.alpha(Theme.m3_tertiary, 0.22)
                        case "success":  return Qt.alpha(Theme.m3_onPrimary, 0.20)
                        case "failed":   return Qt.alpha(Theme.m3_error, 0.22)
                        case "paused":   return Qt.alpha(Theme.m3_onSurface, 0.08)
                        default:         return "transparent"
                    }
                }
                clip: true

                Behavior on radius { NumberAnimation { duration: 280; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }
                Behavior on color  { ColorAnimation { duration: 200 } }

                // زوايا التركيز البصري (Viewfinder Focus Brackets)
                Item {
                    id: focusBrackets
                    anchors.fill: parent
                    anchors.margins: 4
                    visible: badge.stateMode === "scanning"

                    SequentialAnimation on scale {
                        running: badge.stateMode === "scanning"
                        loops: Animation.Infinite
                        NumberAnimation { from: 1.06; to: 0.92; duration: 750; easing.type: Easing.InOutSine }
                        NumberAnimation { from: 0.92; to: 1.06; duration: 750; easing.type: Easing.InOutSine }
                    }

                    // أعلى يسار
                    Rectangle { width: 5; height: 1.5; anchors.top: parent.top; anchors.left: parent.left; color: Theme.m3_tertiary }
                    Rectangle { width: 1.5; height: 5; anchors.top: parent.top; anchors.left: parent.left; color: Theme.m3_tertiary }
                    // أعلى يمين
                    Rectangle { width: 5; height: 1.5; anchors.top: parent.top; anchors.right: parent.right; color: Theme.m3_tertiary }
                    Rectangle { width: 1.5; height: 5; anchors.top: parent.top; anchors.right: parent.right; color: Theme.m3_tertiary }
                    // أسفل يسار
                    Rectangle { width: 5; height: 1.5; anchors.bottom: parent.bottom; anchors.left: parent.left; color: Theme.m3_tertiary }
                    Rectangle { width: 1.5; height: 5; anchors.bottom: parent.bottom; anchors.left: parent.left; color: Theme.m3_tertiary }
                    // أسفل يمين
                    Rectangle { width: 5; height: 1.5; anchors.bottom: parent.bottom; anchors.right: parent.right; color: Theme.m3_tertiary }
                    Rectangle { width: 1.5; height: 5; anchors.bottom: parent.bottom; anchors.right: parent.right; color: Theme.m3_tertiary }
                }

                // أيقونة الوجه / النجاح / الفشل / الإيقاف المؤقت
                Text {
                    id: stateIcon
                    anchors.centerIn: parent
                    text: {
                        switch (badge.stateMode) {
                            case "success": return "󰄬"
                            case "failed":  return "󰀕"
                            case "paused":  return "󰏤"
                            default:        return "󰱬"
                        }
                    }
                    font.pixelSize: badge.compact ? 16 : 19
                    color: badge.accentColor

                    // حركة تكبير ارتدادية عند نجاح التحقق
                    scale: badge.stateMode === "success" ? 1.12 : 1.0
                    Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutBack; easing.overshoot: 1.6 } }
                }

                // شعاع الليزر المسحي المتدرج (Laser Sweep)
                Rectangle {
                    id: scanLaser
                    width: parent.width - 4
                    height: 2
                    radius: 1
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: badge.stateMode === "scanning"
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: "transparent" }
                        GradientStop { position: 0.5; color: Theme.m3_tertiary }
                        GradientStop { position: 1.0; color: "transparent" }
                    }

                    SequentialAnimation on y {
                        running: badge.stateMode === "scanning"
                        loops: Animation.Infinite
                        NumberAnimation { from: 4; to: iconContainer.height - 6; duration: 820; easing.type: Easing.InOutSine }
                        NumberAnimation { from: iconContainer.height - 6; to: 4; duration: 820; easing.type: Easing.InOutSine }
                    }
                }
            }
        }

        // =================================================================
        // 2. النصوص التفاعلية ثنائية المستوى
        // =================================================================
        ColumnLayout {
            spacing: 1

            Text {
                text: {
                    switch (badge.stateMode) {
                        case "scanning": return badge.context.tr("faceScanning")
                        case "success":  return badge.context.tr("faceMatched")
                        case "failed":   return badge.context.tr("faceRetryHint")
                        case "paused":   return badge.context.lang === "ar" ? "المسح متوقف • انقر للتشغيل" : "Face scan paused • Tap to scan"
                        default:         return ""
                    }
                }
                font.pixelSize: badge.compact ? 12 : 13
                font.weight: Font.Bold
                color: badge.labelColor
            }

            // سطر فرعي يظهر في الوضع الموسع لتوجيه المستخدم
            Text {
                visible: !badge.compact && (badge.stateMode === "scanning" || badge.stateMode === "failed")
                text: badge.stateMode === "scanning"
                      ? (badge.context.lang === "ar" ? "انظر مباشرة نحو المستشعر" : "Look directly at IR sensor")
                      : (badge.context.lang === "ar" ? "أو أدخل كلمة المرور بالأسفل" : "Or enter your password below")
                font.pixelSize: 10
                font.weight: Font.Medium
                color: Qt.alpha(badge.labelColor, 0.72)
            }
        }

        // =================================================================
        // 3. كبسولة الإجراء الجانبية (إعادة المحاولة / إيقاف مؤقت)
        // =================================================================
        Rectangle {
            visible: badge.stateMode === "failed" || badge.stateMode === "paused" || (badge.stateMode === "scanning" && badgeMouse.containsMouse)
            width: badge.compact ? 26 : 30
            height: badge.compact ? 26 : 30
            radius: width / 2
            color: badge.stateMode === "failed"
                   ? Qt.alpha(Theme.m3_error, 0.22)
                   : Qt.alpha(badge.accentColor, 0.18)

            Text {
                anchors.centerIn: parent
                text: badge.stateMode === "scanning" ? "󰅖" : "󰑓"
                font.pixelSize: badge.compact ? 13 : 15
                color: badge.accentColor
            }
        }
    }

    MouseArea {
        id: badgeMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (badge.stateMode === "failed" || badge.stateMode === "paused") {
                badge.context.retryFaceManually()
            } else if (badge.stateMode === "scanning") {
                badge.context.stopFace()
            }
        }
    }
}