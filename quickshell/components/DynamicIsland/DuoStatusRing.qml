// DuoStatusRing.qml
import QtQuick
import QtQuick.Shapes
import qs.themes 1.0
import qs.modules 

Item {
    id: root

    // ==========================================
    // 1. الخصائص والحالات (Configuration & State)
    // ==========================================
    property real size: 32
    property real batteryProgress: 0.0      // 0.0 to 1.0
    property bool charging: false
    property bool batteryLow: false
    property string networkType: "wifi"
    property int signalStrength: 0          // 0 to 4
    property string networkIcon: ""

    // ==========================================
    // 2. الحسابات الهندسية الدقيقة (Geometry)
    // ==========================================
    readonly property real ringStroke: Math.max(2.0, root.size * 0.088)
    readonly property real bgRingStroke: Math.max(1.5, root.size * 0.062)
    readonly property real ringRadius: (root.size - root.ringStroke) / 2

    readonly property real dotSize: Math.max(2.6, root.size * 0.095)
    readonly property real dotGap: root.dotSize * 0.35

    readonly property real dotSpread: 38
    readonly property real dotStartAngle: -root.dotSpread / 2
    readonly property real dotStep: root.dotSpread / 3

    readonly property real rowHalfWidth: (4 * root.dotSize + 3 * root.dotGap) / 2

    readonly property real gapHalfDeg: {
        const ratio = Math.max(-1, Math.min(1, root.rowHalfWidth / Math.max(1, root.ringRadius)))
        return Math.asin(ratio) * 180 / Math.PI + 6
    }

    readonly property real gapStartAngle: 90 + root.gapHalfDeg
    readonly property real availableSweep: 360 - root.gapHalfDeg * 2
    readonly property real clampedProgress: Math.max(0.0, Math.min(1.0, root.batteryProgress))
    readonly property real currentSweep: root.availableSweep * root.clampedProgress
    readonly property real tipAngleRad: (root.gapStartAngle + root.currentSweep) * Math.PI / 180

    // ==========================================
    // 3. الألوان وأسماء أيقونات Material Symbols
    // ==========================================
    readonly property color batteryColor: {
        if (charging) return Theme.m3_primary ?? "#7FD89A"
        if (batteryLow || clampedProgress <= 0.20) return Theme.m3_error ?? "#FF5449"
        if (clampedProgress <= 0.45) return "#FFB300"
        return "#34D399"
    }

    readonly property color networkColor: {
        if (networkType === "wifi") return "#58B2FF"
        if (networkType === "ethernet" || networkType === "cellular") return "#34D399"
        return Qt.alpha(Theme.m3_onSurface, 0.38)
    }

    // تحديد اسم أيقونة Material Symbols بناءً على نوع الاتصال وقوة الإشارة
    readonly property string materialNetworkIcon: {
        // إذا تم تمرير اسم أيقونة Material صالح نصياً (وليس رمز Nerd Font مكون من حرف واحد)
        if (networkIcon.length > 2) return networkIcon

        if (networkType === "ethernet") return "lan"
        if (networkType === "cellular") return "signal_cellular_alt"
        if (networkType === "wifi") {
            switch (signalStrength) {
                case 4: return "wifi"
                case 3: return "network_wifi_3_bar"
                case 2: return "network_wifi_2_bar"
                case 1: return "network_wifi_1_bar"
                default: return "wifi_off"
            }
        }
        return "wifi_off"
    }

    implicitWidth: size
    implicitHeight: size

    // ==========================================
    // 4. الهالة المركزية والتوهج (Ambient Inner Glow)
    // ==========================================
    Rectangle {
        id: innerHalo
        width: root.size * 0.68
        height: width
        radius: width / 2
        anchors.centerIn: parent
        color: root.charging ? Qt.alpha(root.batteryColor, 0.14)
             : (root.batteryLow ? Qt.alpha(root.batteryColor, 0.12)
             : Qt.alpha(root.networkColor, 0.08))

        Behavior on color { ColorAnimation { duration: 450 } }

        SequentialAnimation on scale {
            running: root.charging || root.batteryLow
            loops: Animation.Infinite
            NumberAnimation { to: 1.08; duration: 1100; easing.type: Easing.InOutSine }
            NumberAnimation { to: 0.94; duration: 1100; easing.type: Easing.InOutSine }
        }
    }

    // ==========================================
    // 5. مسار الحلقة وقوس البطارية (Arc Shapes)
    // ==========================================
    Shape {
        anchors.fill: parent
        antialiasing: true
        layer.enabled: true
        layer.samples: 8
        layer.smooth: true

        // المسار الخلفي للحلقة
        ShapePath {
            strokeColor: Qt.alpha(Theme.m3_onSurface, 0.10)
            strokeWidth: root.bgRingStroke
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: root.size / 2
                centerY: root.size / 2
                radiusX: root.ringRadius
                radiusY: root.ringRadius
                startAngle: root.gapStartAngle
                sweepAngle: root.availableSweep
            }
        }

        // مسار توهج خفيف تحت قوس البطارية عند الشحن
        ShapePath {
            strokeColor: root.charging ? Qt.alpha(root.batteryColor, 0.28) : "transparent"
            strokeWidth: root.ringStroke * 1.65
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap

            Behavior on strokeColor { ColorAnimation { duration: 400 } }

            PathAngleArc {
                centerX: root.size / 2
                centerY: root.size / 2
                radiusX: root.ringRadius
                radiusY: root.ringRadius
                startAngle: root.gapStartAngle
                sweepAngle: root.currentSweep
            }
        }

        // قوس تقدم البطارية الأساسي
        ShapePath {
            strokeColor: root.batteryColor
            strokeWidth: root.ringStroke
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap

            Behavior on strokeColor { ColorAnimation { duration: 400 } }

            PathAngleArc {
                centerX: root.size / 2
                centerY: root.size / 2
                radiusX: root.ringRadius
                radiusY: root.ringRadius
                startAngle: root.gapStartAngle
                sweepAngle: root.currentSweep

                Behavior on sweepAngle {
                    NumberAnimation { duration: 650; easing.type: Easing.OutQuint }
                }
            }
        }
    }

    // مؤشر مضيء صغير في طرف قوس البطارية
    Rectangle {
        id: arcTipCap
        width: root.ringStroke * 0.55
        height: width
        radius: width / 2
        color: "#FFFFFF"
        opacity: root.clampedProgress > 0.03 ? 0.85 : 0.0
        antialiasing: true

        x: (root.size / 2) + Math.cos(root.tipAngleRad) * root.ringRadius - width / 2
        y: (root.size / 2) + Math.sin(root.tipAngleRad) * root.ringRadius - height / 2

        Behavior on opacity { NumberAnimation { duration: 250 } }
    }

    // ==========================================
    // 6. أيقونة الشبكة المركزية (باستخدام MaterialSymbol)
    // ==========================================
    MaterialSymbol {
        id: centerGlyph
        anchors.centerIn: parent
        icon: root.materialNetworkIcon
        size: Math.round(root.size * 0.44)
        color: root.networkColor
        filled: root.networkType !== "none" && root.signalStrength > 0
        iconWeight: 500
        animateChange: true
    }

    // ==========================================
    // 7. نقاط قوة الإشارة السفلية (iPhone Duo Signal Dots)
    // ==========================================
    Repeater {
        model: 4
        delegate: Rectangle {
            required property int index
            readonly property real angleDeg: root.dotStartAngle + index * root.dotStep
            readonly property real angleRad: angleDeg * Math.PI / 180
            readonly property real center: root.size / 2
            readonly property bool isActive: index < root.signalStrength

            width: root.dotSize * (isActive ? 1.18 : 0.92)
            height: root.dotSize * (isActive ? 1.05 : 0.92)
            radius: height / 2

            rotation: -angleDeg
            transformOrigin: Item.Center

            x: center + Math.sin(angleRad) * root.ringRadius - width / 2
            y: center + Math.cos(angleRad) * root.ringRadius - height / 2

            color: isActive ? root.networkColor : Qt.alpha(Theme.m3_onSurface, 0.16)
            border.width: Math.max(0.8, root.size * 0.018)
            border.color: Theme.m3_surfaceContainerLowest ?? "#0d0d10"
            antialiasing: true

            scale: isActive ? 1.05 : 0.88

            Behavior on width { NumberAnimation { duration: 280; easing.type: Easing.OutBack } }
            Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.OutBack } }
            Behavior on color { ColorAnimation { duration: 260 } }
        }
    }

    // ==========================================
    // 8. شارة الشحن العلوية (باستخدام MaterialSymbol)
    // ==========================================
    Rectangle {
        id: chargingBadge
        width: root.size * 0.36
        height: width
        radius: width / 2

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: -height * 0.42

        color: Theme.m3_surfaceContainerLowest ?? "#0d0d10"
        border.width: Math.max(1.2, root.size * 0.035)
        border.color: root.batteryColor
        antialiasing: true

        scale: root.charging ? 1.0 : 0.3
        opacity: root.charging ? 1.0 : 0.0
        visible: opacity > 0.01

        Behavior on scale { NumberAnimation { duration: 420; easing.type: Easing.OutBack } }
        Behavior on opacity { NumberAnimation { duration: 220 } }
        Behavior on border.color { ColorAnimation { duration: 300 } }

        MaterialSymbol {
            id: boltIcon
            anchors.centerIn: parent
            icon: "bolt"
            size: Math.round(parent.width * 0.72)
            color: root.batteryColor
            filled: true
            iconWeight: 600

            SequentialAnimation on scale {
                running: root.charging && chargingBadge.visible
                loops: Animation.Infinite
                NumberAnimation { to: 1.16; duration: 850; easing.type: Easing.InOutSine }
                NumberAnimation { to: 0.90; duration: 850; easing.type: Easing.InOutSine }
            }
        }
    }
}