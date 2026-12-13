// components/lockscreen/ExpressiveClock.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import qs.themes 1.0
import qs.Config
import qs.modules
import qs.modules.RoundedPolygon
import qs.services

Item {
    id: clockRoot

    // ===== الخصائص العامة =====
    required property var context
    required property var currentDate
    property bool compact: false      // true عند فتح بطاقة المصادقة
    property bool hasMedia: false     // true عند وجود وسائط قيد التشغيل
    property bool dimmed: false       // true في وضع AOD
    property real baseClockPx: 256

    // اللون الرئيسي وسُمك الخط المرتبطان بـ LockSettingsService
    readonly property color mainTone: {
        switch (LockSettingsService.clockColorMode) {
            case "tertiary":  return Theme.m3_tertiary
            case "onSurface": return Theme.m3_onSurface
            case "white":     return "#FFFFFF"
            default:          return Theme.m3_primary
        }
    }

    readonly property int mainWeight: {
        switch (LockSettingsService.clockWeight) {
            case "normal": return Font.Normal
            case "bold":   return Font.Bold
            default:       return Font.Black
        }
    }

    // ===== الأنماط (18 نمطًا) =====
    property string clockStyle: "stacked"
    readonly property var clockStyles: [
        "stacked", "editorial", "split", "analog", "ornate", "orbital", "bento", "minimal", "binary",
        "cookie", "rings", "flip", "capsules", "outline", "datecard", "dots", "desk", "swiss"
    ]

    // ثوابت الفيزياء الحركية (M3 Expressive Spring Tokens)
    readonly property int springFast: 240
    readonly property int springMedium: 380
    readonly property int springSlow: 520

    // قيم الوقت المنسقة
    readonly property string hourStr: context.digits(context.hourOf(currentDate))
    readonly property string hourPad: context.digits(context.pad(context.hourOf(currentDate)))
    readonly property string minStr:  context.digits(context.pad(currentDate.getMinutes()))
    readonly property string secStr:  context.digits(context.pad(currentDate.getSeconds()))
    readonly property int rawHours:   currentDate.getHours()
    readonly property int rawMinutes: currentDate.getMinutes()
    readonly property int rawSeconds: currentDate.getSeconds()
    readonly property string dayName:   currentDate.toLocaleDateString(Qt.locale(context.lang === "ar" ? "ar" : "en"), "dddd")
    readonly property string monthName: currentDate.toLocaleDateString(Qt.locale(context.lang === "ar" ? "ar" : "en"), "MMMM")

    // زوايا عقارب النمطين desk و swiss
    readonly property real deskHourAngle:   ((rawHours % 12) + rawMinutes / 60 + rawSeconds / 3600) * 30
    readonly property real deskMinuteAngle: (rawMinutes + rawSeconds / 60) * 6
    readonly property real deskSecondAngle: rawSeconds * 6

    signal styleCycled(string newStyle)

    function isStyle(n) { return !compact && clockStyle === n }

    function repaintCanvases() {
        if (analogCanvas.visible) analogCanvas.requestPaint()
        if (orbitalCanvas.visible) orbitalCanvas.requestPaint()
        if (ringsCanvas.visible) ringsCanvas.requestPaint()
    }

    function cycleStyle(reverse) {
        const idx = clockStyles.indexOf(clockStyle)
        const len = clockStyles.length
        const nextIdx = reverse ? (idx - 1 + len) % len : (idx + 1) % len
        clockStyle = clockStyles[nextIdx]
        repaintCanvases()
        styleCycled(clockStyle)
    }

    function styleLabel() {
        const isAr = context.lang === "ar"
        switch (clockStyle) {
            case "stacked":   return isAr ? "مكدسة"    : "Stacked"
            case "editorial": return isAr ? "أفقية"    : "Editorial"
            case "split":     return isAr ? "منقسمة"   : "Split"
            case "analog":    return isAr ? "تناظرية"  : "Analog"
            case "ornate":    return isAr ? "مزخرفة"   : "Ornate"
            case "orbital":   return isAr ? "مدارية"   : "Orbital"
            case "bento":     return isAr ? "بطاقات"   : "Bento"
            case "minimal":   return isAr ? "بسيطة"    : "Minimal"
            case "binary":    return isAr ? "ثنائية"   : "Binary"
            case "cookie":    return isAr ? "كوكي"     : "Cookie"
            case "rings":     return isAr ? "حلقات"    : "Rings"
            case "flip":      return isAr ? "قلابة"    : "Flip"
            case "capsules":  return isAr ? "كبسولات"  : "Capsules"
            case "outline":   return isAr ? "مفرغة"    : "Outline"
            case "datecard":  return isAr ? "مع التاريخ" : "Date Card"
            case "dots":      return isAr ? "نقاط"     : "Dots"
            case "desk":      return isAr ? "سطح المكتب" : "Desktop"
            case "swiss":     return isAr ? "سويسرية"  : "Swiss"
            default:          return "Stacked"
        }
    }

    function periodText() {
        const isPm = currentDate.getHours() >= 12
        if (context.lang === "ar") return isPm ? "م" : "ص"
        return isPm ? "PM" : "AM"
    }

    onCurrentDateChanged: repaintCanvases()

    implicitHeight: {
        if (compact) return 108
        switch (clockStyle) {
            case "stacked":  return hasMedia ? 198 : 280
            case "analog":   return hasMedia ? 190 : 246
            case "orbital":  return hasMedia ? 196 : 254
            case "cookie":
            case "rings":
            case "desk":
            case "swiss":
            case "dots":     return hasMedia ? 196 : 254
            case "bento":    return hasMedia ? 156 : 196
            case "ornate":   return hasMedia ? 155 : 195
            case "binary":   return hasMedia ? 156 : 196
            case "flip":
            case "capsules": return hasMedia ? 150 : 190
            default:         return hasMedia ? 135 : 170
        }
    }

    Behavior on implicitHeight {
        NumberAnimation { duration: springSlow; easing.type: Easing.OutBack; easing.overshoot: 1.1 }
    }

    // ===== تفاعل اللمس والتمرير =====
    scale: clockMouse.containsPress ? 0.96 : (clockMouse.containsMouse && !compact && LockSettingsService.clockClickCycle ? 1.015 : 1.0)
    Behavior on scale {
        NumberAnimation { duration: springFast; easing.type: Easing.OutBack; easing.overshoot: 1.4 }
    }

    MouseArea {
        id: clockMouse
        anchors.fill: parent
        enabled: !clockRoot.compact && LockSettingsService.clockClickCycle
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: mouse => clockRoot.cycleStyle(mouse.button === Qt.RightButton)
        onWheel: wheel => {
            if (wheel.angleDelta.y > 0) clockRoot.cycleStyle(true)
            else if (wheel.angleDelta.y < 0) clockRoot.cycleStyle(false)
        }
    }

    // ===== 1. Stacked =====
    ColumnLayout {
        anchors.centerIn: parent
        spacing: -32
        opacity: (!clockRoot.compact && clockRoot.clockStyle === "stacked") ? 1.0 : 0.0
        scale: (!clockRoot.compact && clockRoot.clockStyle === "stacked") ? (clockRoot.hasMedia ? 0.76 : 1.0) : 0.65
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on scale   { NumberAnimation { duration: clockRoot.springSlow; easing.type: Easing.OutBack; easing.overshoot: 1.15 } }

        Text {
            Layout.alignment: Qt.AlignHCenter
            font.family: Appearance.fontchang
            text: clockRoot.hourStr
            font.pixelSize: Math.round(clockRoot.baseClockPx)
            font.weight: clockRoot.mainWeight
            font.letterSpacing: 4
            color: clockRoot.mainTone
            lineHeight: 1.08
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            font.family: Appearance.fontchang
            text: clockRoot.minStr
            font.pixelSize: Math.round(clockRoot.baseClockPx)
            font.weight: Font.Bold
            font.letterSpacing: 4
            color: Theme.m3_tertiary
            opacity: 0.92
        }
    }

    // ===== 2. Editorial =====
    RowLayout {
        anchors.centerIn: parent
        spacing: 6
        LayoutMirroring.enabled: false
        opacity: (!clockRoot.compact && clockRoot.clockStyle === "editorial") ? 1.0 : 0.0
        scale: (!clockRoot.compact && clockRoot.clockStyle === "editorial") ? (clockRoot.hasMedia ? 0.82 : 1.0) : 0.72
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on scale   { NumberAnimation { duration: clockRoot.springSlow; easing.type: Easing.OutBack } }

        Text {
            font.family: Appearance.fontchang
            text: clockRoot.hourStr
            font.pixelSize: 136; font.weight: clockRoot.mainWeight; color: clockRoot.mainTone
        }
        Text {
            font.family: Appearance.fontchang
            text: ":"
            font.pixelSize: 120; font.weight: Font.Bold; color: Theme.m3_tertiary
            SequentialAnimation on opacity {
                running: clockRoot.isStyle("editorial") && !clockRoot.dimmed
                loops: Animation.Infinite
                NumberAnimation { to: 0.3; duration: 750 }
                NumberAnimation { to: 1.0; duration: 750 }
            }
        }
        Text {
            font.family: Appearance.fontchang
            text: clockRoot.minStr
            font.pixelSize: 136; font.weight: Font.Bold; color: Theme.m3_onSurface
        }
        Text {
            visible: LockSettingsService.showSeconds
            font.family: Appearance.fontchang
            text: ":" + clockRoot.secStr
            font.pixelSize: 56; font.weight: Font.Bold; color: Theme.m3_onSurfaceVariant
            Layout.alignment: Qt.AlignBottom
            Layout.bottomMargin: 18
        }
    }

    // ===== 3. Split =====
    RowLayout {
        anchors.centerIn: parent
        spacing: 14
        LayoutMirroring.enabled: false
        opacity: (!clockRoot.compact && clockRoot.clockStyle === "split") ? 1.0 : 0.0
        scale: (!clockRoot.compact && clockRoot.clockStyle === "split") ? (clockRoot.hasMedia ? 0.82 : 1.0) : 0.72
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on scale   { NumberAnimation { duration: clockRoot.springSlow; easing.type: Easing.OutBack } }

        Text {
            font.family: Appearance.fontchang
            text: clockRoot.hourStr
            font.pixelSize: 134; font.weight: clockRoot.mainWeight; color: Theme.m3_onSurface
        }
        Rectangle {
            width: 10; height: 96; radius: 5
            color: Theme.m3_tertiary
        }
        Rectangle {
            implicitWidth: splitMinTxt.implicitWidth + 32
            height: 124; radius: 34
            color: Theme.m3_primaryContainer
            Text {
                id: splitMinTxt
                anchors.centerIn: parent
                font.family: Appearance.fontchang
                text: clockRoot.minStr
                font.pixelSize: 112; font.weight: Font.Black; color: Theme.m3_onPrimaryContainer
            }
        }
    }

    // ===== 4. Analog =====
    Item {
        anchors.centerIn: parent
        width: clockRoot.hasMedia ? 176 : 230
        height: width
        opacity: (!clockRoot.compact && clockRoot.clockStyle === "analog") ? 1.0 : 0.0
        scale: (!clockRoot.compact && clockRoot.clockStyle === "analog") ? 1.0 : 0.72
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on scale   { NumberAnimation { duration: clockRoot.springSlow; easing.type: Easing.OutBack } }
        onVisibleChanged: if (visible) analogCanvas.requestPaint()

        Rectangle {
            anchors.fill: parent
            radius: 58
            color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.78)
            border.color: Qt.alpha(clockRoot.mainTone, 0.38)
            border.width: 2
            Rectangle {
                anchors.fill: parent
                anchors.margins: 4
                radius: 54
                color: "transparent"
                border.color: Qt.alpha(Theme.m3_onSurface, 0.08)
                border.width: 1
            }
        }

        Rectangle {
            anchors.right: parent.right
            anchors.rightMargin: 28
            anchors.verticalCenter: parent.verticalCenter
            width: 28; height: 22; radius: 7
            color: Qt.alpha(Theme.m3_secondaryContainer, 0.85)
            Text {
                anchors.centerIn: parent
                text: clockRoot.context.digits(clockRoot.currentDate.getDate())
                font.pixelSize: 11; font.weight: Font.Black
                color: Theme.m3_onSecondaryContainer
            }
        }

        Canvas {
            id: analogCanvas
            anchors.fill: parent
            antialiasing: true
            onPaint: {
                const ctx2d = getContext("2d")
                const w = width, h = height
                const cx = w / 2, cy = h / 2
                const r = Math.min(cx, cy) - 18
                ctx2d.clearRect(0, 0, w, h)

                for (let i = 0; i < 12; i++) {
                    const ang = (i * 30 - 90) * Math.PI / 180
                    const isQuarter = i % 3 === 0
                    const inner = r - (isQuarter ? 14 : 7)
                    ctx2d.beginPath()
                    ctx2d.moveTo(cx + Math.cos(ang) * inner, cy + Math.sin(ang) * inner)
                    ctx2d.lineTo(cx + Math.cos(ang) * r, cy + Math.sin(ang) * r)
                    ctx2d.lineWidth = isQuarter ? 4 : 2.2
                    ctx2d.lineCap = "round"
                    ctx2d.strokeStyle = isQuarter ? clockRoot.mainTone : Qt.alpha(Theme.m3_onSurfaceVariant, 0.45)
                    ctx2d.stroke()
                }

                const now = clockRoot.currentDate
                const hrs = now.getHours() % 12
                const mins = now.getMinutes()
                const secs = now.getSeconds()

                const hAng = ((hrs + mins / 60) * 30 - 90) * Math.PI / 180
                ctx2d.beginPath()
                ctx2d.moveTo(cx, cy)
                ctx2d.lineTo(cx + Math.cos(hAng) * (r * 0.52), cy + Math.sin(hAng) * (r * 0.52))
                ctx2d.lineWidth = 8
                ctx2d.lineCap = "round"
                ctx2d.strokeStyle = Theme.m3_onSurface
                ctx2d.stroke()

                const mAng = ((mins + secs / 60) * 6 - 90) * Math.PI / 180
                ctx2d.beginPath()
                ctx2d.moveTo(cx, cy)
                ctx2d.lineTo(cx + Math.cos(mAng) * (r * 0.78), cy + Math.sin(mAng) * (r * 0.78))
                ctx2d.lineWidth = 5.5
                ctx2d.lineCap = "round"
                ctx2d.strokeStyle = clockRoot.mainTone
                ctx2d.stroke()

                const sAng = (secs * 6 - 90) * Math.PI / 180
                ctx2d.beginPath()
                ctx2d.moveTo(cx - Math.cos(sAng) * 14, cy - Math.sin(sAng) * 14)
                ctx2d.lineTo(cx + Math.cos(sAng) * (r * 0.85), cy + Math.sin(sAng) * (r * 0.85))
                ctx2d.lineWidth = 2.5
                ctx2d.lineCap = "round"
                ctx2d.strokeStyle = Theme.m3_tertiary
                ctx2d.stroke()

                ctx2d.beginPath()
                ctx2d.arc(cx, cy, 6, 0, Math.PI * 2)
                ctx2d.fillStyle = Theme.m3_tertiary
                ctx2d.fill()
            }
        }
    }

    // ===== 5. Ornate =====
    Rectangle {
        anchors.centerIn: parent
        implicitWidth: ornateRow.implicitWidth + 44
        implicitHeight: 152
        radius: 44
        color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.78)
        border.color: Qt.alpha(clockRoot.mainTone, 0.35)
        border.width: 1.5
        opacity: (!clockRoot.compact && clockRoot.clockStyle === "ornate") ? 1.0 : 0.0
        scale: (!clockRoot.compact && clockRoot.clockStyle === "ornate") ? (clockRoot.hasMedia ? 0.80 : 1.0) : 0.72
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on scale   { NumberAnimation { duration: clockRoot.springSlow; easing.type: Easing.OutBack; easing.overshoot: 1.25 } }

        RowLayout {
            id: ornateRow
            anchors.centerIn: parent
            spacing: 14
            LayoutMirroring.enabled: false

            Text {
                font.family: Appearance.fontchang
                text: clockRoot.hourStr
                font.pixelSize: 112
                font.weight: clockRoot.mainWeight
                color: clockRoot.mainTone
            }

            ColumnLayout {
                Layout.alignment: Qt.AlignVCenter
                spacing: 8

                Text {
                    id: starGlyph
                    Layout.alignment: Qt.AlignHCenter
                    text: "✦"
                    font.pixelSize: 34
                    color: Theme.m3_tertiary
                    SequentialAnimation on scale {
                        running: clockRoot.isStyle("ornate") && !clockRoot.dimmed
                        loops: Animation.Infinite
                        NumberAnimation { to: 1.25; duration: 900; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 0.90; duration: 900; easing.type: Easing.InOutSine }
                    }
                    RotationAnimation on rotation {
                        running: clockRoot.isStyle("ornate") && !clockRoot.dimmed
                        loops: Animation.Infinite
                        from: 0; to: 360; duration: 12000
                    }
                }

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: periodLbl.implicitWidth + 14
                    height: 24; radius: 12
                    color: Theme.m3_tertiaryContainer
                    Text {
                        id: periodLbl
                        anchors.centerIn: parent
                        text: clockRoot.periodText()
                        font.pixelSize: 11
                        font.weight: Font.Black
                        color: Theme.m3_onTertiaryContainer
                    }
                }
            }

            Text {
                font.family: Appearance.fontchang
                text: clockRoot.minStr
                font.pixelSize: 112
                font.weight: Font.Bold
                color: Theme.m3_onSurface
            }
        }
    }

    // ===== 6. Orbital =====
    Item {
        anchors.centerIn: parent
        width: clockRoot.hasMedia ? 184 : 240
        height: width
        opacity: (!clockRoot.compact && clockRoot.clockStyle === "orbital") ? 1.0 : 0.0
        scale: (!clockRoot.compact && clockRoot.clockStyle === "orbital") ? 1.0 : 0.72
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on scale   { NumberAnimation { duration: clockRoot.springSlow; easing.type: Easing.OutBack } }
        onVisibleChanged: if (visible) orbitalCanvas.requestPaint()

        Rectangle {
            anchors.fill: parent
            anchors.margins: 10
            radius: width / 2
            color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.72)
        }

        Canvas {
            id: orbitalCanvas
            anchors.fill: parent
            antialiasing: true
            onPaint: {
                const ctx = getContext("2d")
                const w = width, h = height
                const cx = w / 2, cy = h / 2
                const r = Math.min(cx, cy) - 10
                ctx.clearRect(0, 0, w, h)

                ctx.beginPath()
                ctx.arc(cx, cy, r, 0, Math.PI * 2)
                ctx.lineWidth = 6
                ctx.strokeStyle = Qt.alpha(Theme.m3_onSurface, 0.12)
                ctx.stroke()

                const prog = clockRoot.rawSeconds / 60.0
                const startAng = -Math.PI / 2
                const endAng = startAng + prog * Math.PI * 2
                ctx.beginPath()
                ctx.arc(cx, cy, r, startAng, endAng)
                ctx.lineWidth = 6
                ctx.lineCap = "round"
                ctx.strokeStyle = clockRoot.mainTone
                ctx.stroke()

                const dotX = cx + Math.cos(endAng) * r
                const dotY = cy + Math.sin(endAng) * r
                ctx.beginPath()
                ctx.arc(dotX, dotY, 6.5, 0, Math.PI * 2)
                ctx.fillStyle = Theme.m3_tertiary
                ctx.fill()
            }
        }

        ColumnLayout {
            anchors.centerIn: parent
            spacing: -6
            Text {
                Layout.alignment: Qt.AlignHCenter
                font.family: Appearance.fontchang
                text: clockRoot.hourStr
                font.pixelSize: clockRoot.hasMedia ? 56 : 74
                font.weight: clockRoot.mainWeight
                color: clockRoot.mainTone
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                font.family: Appearance.fontchang
                text: clockRoot.minStr
                font.pixelSize: clockRoot.hasMedia ? 56 : 74
                font.weight: Font.Bold
                color: Theme.m3_onSurface
            }
            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 4
                implicitWidth: orbSecTxt.implicitWidth + 14
                height: 20; radius: 10
                color: Qt.alpha(Theme.m3_tertiaryContainer, 0.85)
                Text {
                    id: orbSecTxt
                    anchors.centerIn: parent
                    text: clockRoot.secStr + " " + clockRoot.periodText()
                    font.pixelSize: 10; font.weight: Font.Black
                    color: Theme.m3_onTertiaryContainer
                }
            }
        }
    }

    // ===== 7. Bento =====
    RowLayout {
        anchors.centerIn: parent
        spacing: 14
        LayoutMirroring.enabled: false
        opacity: (!clockRoot.compact && clockRoot.clockStyle === "bento") ? 1.0 : 0.0
        scale: (!clockRoot.compact && clockRoot.clockStyle === "bento") ? (clockRoot.hasMedia ? 0.80 : 1.0) : 0.72
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on scale   { NumberAnimation { duration: clockRoot.springSlow; easing.type: Easing.OutBack; easing.overshoot: 1.18 } }

        Rectangle {
            width: 154; height: 168; radius: 38
            color: Theme.m3_primaryContainer
            border.width: 1.5
            border.color: Qt.alpha(Theme.m3_primary, 0.35)
            Text {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.margins: 16
                text: clockRoot.periodText()
                font.pixelSize: 12; font.weight: Font.Black
                color: Qt.alpha(Theme.m3_onPrimaryContainer, 0.75)
            }
            Text {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: 4
                font.family: Appearance.fontchang
                text: clockRoot.hourStr
                font.pixelSize: 104
                font.weight: clockRoot.mainWeight
                color: Theme.m3_onPrimaryContainer
            }
        }

        Rectangle {
            width: 154; height: 168; radius: 38
            color: Theme.m3_tertiaryContainer
            border.width: 1.5
            border.color: Qt.alpha(Theme.m3_tertiary, 0.35)
            Text {
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: 16
                text: clockRoot.secStr
                font.pixelSize: 12; font.weight: Font.Black
                color: Qt.alpha(Theme.m3_onTertiaryContainer, 0.75)
            }
            Text {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: 4
                font.family: Appearance.fontchang
                text: clockRoot.minStr
                font.pixelSize: 104
                font.weight: Font.Black
                color: Theme.m3_onTertiaryContainer
            }
            Rectangle {
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 14
                anchors.horizontalCenter: parent.horizontalCenter
                width: 96; height: 5; radius: 2.5
                color: Qt.alpha(Theme.m3_onTertiaryContainer, 0.18)
                Rectangle {
                    height: parent.height
                    radius: 2.5
                    width: parent.width * (clockRoot.rawSeconds / 59.0)
                    color: Theme.m3_onTertiaryContainer
                    Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                }
            }
        }
    }

    // ===== 8. Minimal =====
    RowLayout {
        anchors.centerIn: parent
        spacing: 18
        LayoutMirroring.enabled: false
        opacity: (!clockRoot.compact && clockRoot.clockStyle === "minimal") ? 1.0 : 0.0
        scale: (!clockRoot.compact && clockRoot.clockStyle === "minimal") ? (clockRoot.hasMedia ? 0.82 : 1.0) : 0.72
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on scale   { NumberAnimation { duration: clockRoot.springSlow; easing.type: Easing.OutBack } }

        Text {
            font.family: Appearance.fontchang
            text: clockRoot.hourStr
            font.pixelSize: 128
            font.weight: Font.Light
            color: Theme.m3_onSurface
        }
        Rectangle {
            width: 3; height: 92; radius: 1.5
            gradient: Gradient {
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.5; color: clockRoot.mainTone }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }
        Text {
            font.family: Appearance.fontchang
            text: clockRoot.minStr
            font.pixelSize: 128
            font.weight: clockRoot.mainWeight
            color: clockRoot.mainTone
        }
        ColumnLayout {
            Layout.alignment: Qt.AlignVCenter
            spacing: 4
            Text {
                text: clockRoot.periodText()
                font.pixelSize: 13; font.weight: Font.Black
                color: Theme.m3_tertiary
            }
            Text {
                text: clockRoot.secStr
                font.pixelSize: 13; font.weight: Font.Bold
                color: Theme.m3_onSurfaceVariant
            }
        }
    }

    // ===== 9. Binary =====
    Rectangle {
        anchors.centerIn: parent
        implicitWidth: binaryCol.implicitWidth + 44
        implicitHeight: binaryCol.implicitHeight + 30
        radius: 32
        color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.78)
        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.45)
        border.width: 1.5
        opacity: (!clockRoot.compact && clockRoot.clockStyle === "binary") ? 1.0 : 0.0
        scale: (!clockRoot.compact && clockRoot.clockStyle === "binary") ? (clockRoot.hasMedia ? 0.84 : 1.0) : 0.72
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on scale   { NumberAnimation { duration: clockRoot.springSlow; easing.type: Easing.OutBack } }

        ColumnLayout {
            id: binaryCol
            anchors.centerIn: parent
            spacing: 12

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                LayoutMirroring.enabled: false
                spacing: 10

                Repeater {
                    model: {
                        const h = clockRoot.context.use24h ? clockRoot.rawHours : (clockRoot.rawHours % 12 === 0 ? 12 : clockRoot.rawHours % 12)
                        const m = clockRoot.rawMinutes
                        const s = clockRoot.rawSeconds
                        return [
                            Math.floor(h / 10), h % 10,
                            Math.floor(m / 10), m % 10,
                            Math.floor(s / 10), s % 10
                        ]
                    }
                    delegate: ColumnLayout {
                        id: bitCol
                        required property int index
                        required property int modelData
                        spacing: 6
                        Layout.rightMargin: (index === 1 || index === 3) ? 8 : 0

                        Repeater {
                            model: [8, 4, 2, 1]
                            delegate: Rectangle {
                                required property int modelData
                                readonly property bool bitOn: (bitCol.modelData & modelData) !== 0
                                readonly property color activeTone: bitCol.index < 2
                                                                  ? clockRoot.mainTone
                                                                  : (bitCol.index < 4 ? Theme.m3_tertiary : Theme.m3_secondary)
                                width: 16; height: 16
                                radius: bitOn ? 5 : 8
                                scale: bitOn ? 1.08 : 0.88
                                color: bitOn ? activeTone : Qt.alpha(Theme.m3_onSurface, 0.12)
                                Behavior on radius { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                                Behavior on scale  { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                                Behavior on color  { ColorAnimation { duration: 180 } }
                            }
                        }
                    }
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: clockRoot.hourStr + " : " + clockRoot.minStr + " : " + clockRoot.secStr + "  " + clockRoot.periodText()
                font.pixelSize: 13
                font.weight: Font.Black
                font.letterSpacing: 2
                color: Theme.m3_onSurfaceVariant
            }
        }
    }

    // ===== 10. Cookie =====
    Item {
        id: cookieRoot
        readonly property bool active: clockRoot.isStyle("cookie")
        anchors.centerIn: parent
        width: clockRoot.hasMedia ? 184 : 240; height: width
        opacity: active ? 1.0 : 0.0
        scale: active ? (clockRoot.hasMedia ? 0.82 : 1.0) : 0.72
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on scale   { NumberAnimation { duration: clockRoot.springSlow; easing.type: Easing.OutBack; easing.overshoot: 1.15 } }

        Canvas {
            id: cookieCanvas
            anchors.fill: parent
            antialiasing: true
            property color fillColor: Theme.m3_primaryContainer
            onFillColorChanged: requestPaint()
            onWidthChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                const cx = width / 2, cy = height / 2
                const R = Math.min(cx, cy) * 0.9
                const lobes = 12, amp = 0.07
                ctx.beginPath()
                for (let i = 0; i <= 240; i++) {
                    const t = i / 240 * Math.PI * 2
                    const rr = R * (1 - amp + amp * Math.cos(lobes * t))
                    const x = cx + Math.cos(t) * rr, y = cy + Math.sin(t) * rr
                    if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y)
                }
                ctx.closePath()
                ctx.fillStyle = fillColor
                ctx.fill()
            }
            RotationAnimation on rotation {
                running: cookieRoot.active && !clockRoot.dimmed
                loops: Animation.Infinite
                from: 0; to: 360; duration: 40000
            }
        }

        ColumnLayout {
            anchors.centerIn: parent
            spacing: -8
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: clockRoot.hourStr
                font.family: Appearance.fontchang
                font.pixelSize: clockRoot.hasMedia ? 62 : 82
                font.weight: clockRoot.mainWeight
                color: Theme.m3_onPrimaryContainer
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: clockRoot.minStr
                font.family: Appearance.fontchang
                font.pixelSize: clockRoot.hasMedia ? 62 : 82
                font.weight: Font.Bold
                color: Theme.m3_tertiary
            }
        }
    }

    // ===== 11. Rings =====
    Item {
        readonly property bool active: clockRoot.isStyle("rings")
        anchors.centerIn: parent
        width: clockRoot.hasMedia ? 184 : 240; height: width
        opacity: active ? 1.0 : 0.0
        scale: active ? (clockRoot.hasMedia ? 0.82 : 1.0) : 0.72
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on scale   { NumberAnimation { duration: clockRoot.springSlow; easing.type: Easing.OutBack; easing.overshoot: 1.15 } }
        onVisibleChanged: if (visible) ringsCanvas.requestPaint()

        Canvas {
            id: ringsCanvas
            anchors.fill: parent
            antialiasing: true
            onPaint: {
                const ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                const cx = width / 2, cy = height / 2
                const base = Math.min(cx, cy) - 8
                const h12 = (clockRoot.rawHours % 12) + clockRoot.rawMinutes / 60
                const rings = [
                    { r: base,      p: clockRoot.rawSeconds / 60,                                c: Theme.m3_tertiary },
                    { r: base - 17, p: (clockRoot.rawMinutes + clockRoot.rawSeconds / 60) / 60,  c: clockRoot.mainTone },
                    { r: base - 34, p: h12 / 12,                                                 c: Theme.m3_secondary }
                ]
                ctx.lineWidth = 9
                ctx.lineCap = "round"
                for (const g of rings) {
                    ctx.beginPath()
                    ctx.arc(cx, cy, g.r, 0, Math.PI * 2)
                    ctx.strokeStyle = Qt.alpha(Theme.m3_onSurface, 0.1)
                    ctx.stroke()
                    if (g.p > 0.002) {
                        ctx.beginPath()
                        ctx.arc(cx, cy, g.r, -Math.PI / 2, -Math.PI / 2 + g.p * Math.PI * 2)
                        ctx.strokeStyle = g.c
                        ctx.stroke()
                    }
                }
            }
        }

        ColumnLayout {
            anchors.centerIn: parent
            spacing: -4
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: clockRoot.hourStr + ":" + clockRoot.minStr
                font.family: Appearance.fontchang
                font.pixelSize: clockRoot.hasMedia ? 36 : 46
                font.weight: clockRoot.mainWeight
                color: Theme.m3_onSurface
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: clockRoot.periodText()
                font.pixelSize: 12; font.weight: Font.Black
                color: Theme.m3_onSurfaceVariant
            }
        }
    }

    // ===== 12. Flip =====
    Item {
        readonly property bool active: clockRoot.isStyle("flip")
        anchors.centerIn: parent
        width: flipRow.implicitWidth; height: flipRow.implicitHeight
        opacity: active ? 1.0 : 0.0
        scale: active ? (clockRoot.hasMedia ? 0.8 : 1.0) : 0.72
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on scale   { NumberAnimation { duration: clockRoot.springSlow; easing.type: Easing.OutBack; easing.overshoot: 1.15 } }

        RowLayout {
            id: flipRow
            spacing: 8
            LayoutMirroring.enabled: false

            Repeater {
                model: 2
                delegate: Rectangle {
                    id: hCard
                    required property int index
                    readonly property string digit: clockRoot.hourPad.charAt(index)
                    width: 74; height: 110; radius: 24
                    color: Theme.m3_primaryContainer
                    clip: true
                    onDigitChanged: hFlip.restart()
                    Text {
                        id: hTxt
                        anchors.centerIn: parent
                        text: hCard.digit
                        font.family: Appearance.fontchang
                        font.pixelSize: 78; font.weight: clockRoot.mainWeight
                        color: Theme.m3_onPrimaryContainer
                    }
                    SequentialAnimation {
                        id: hFlip
                        ParallelAnimation {
                            NumberAnimation { target: hTxt; property: "scale"; to: 0.6; duration: 90; easing.type: Easing.InCubic }
                            NumberAnimation { target: hTxt; property: "opacity"; to: 0; duration: 90 }
                        }
                        ParallelAnimation {
                            NumberAnimation { target: hTxt; property: "scale"; to: 1; duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.6 }
                            NumberAnimation { target: hTxt; property: "opacity"; to: 1; duration: 200 }
                        }
                    }
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width; height: 2
                        color: Qt.alpha(Theme.m3_surface, 0.55)
                    }
                }
            }

            Rectangle {
                width: 8; height: 8; radius: 4
                color: Theme.m3_tertiary
                Layout.leftMargin: 2; Layout.rightMargin: 2
            }

            Repeater {
                model: 2
                delegate: Rectangle {
                    id: mCard
                    required property int index
                    readonly property string digit: clockRoot.minStr.charAt(index)
                    width: 74; height: 110; radius: 24
                    color: Theme.m3_tertiaryContainer
                    clip: true
                    onDigitChanged: mFlip.restart()
                    Text {
                        id: mTxt
                        anchors.centerIn: parent
                        text: mCard.digit
                        font.family: Appearance.fontchang
                        font.pixelSize: 78; font.weight: Font.Black
                        color: Theme.m3_onTertiaryContainer
                    }
                    SequentialAnimation {
                        id: mFlip
                        ParallelAnimation {
                            NumberAnimation { target: mTxt; property: "scale"; to: 0.6; duration: 90; easing.type: Easing.InCubic }
                            NumberAnimation { target: mTxt; property: "opacity"; to: 0; duration: 90 }
                        }
                        ParallelAnimation {
                            NumberAnimation { target: mTxt; property: "scale"; to: 1; duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.6 }
                            NumberAnimation { target: mTxt; property: "opacity"; to: 1; duration: 200 }
                        }
                    }
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width; height: 2
                        color: Qt.alpha(Theme.m3_surface, 0.55)
                    }
                }
            }
        }
    }

    // ===== 13. Capsules =====
    Item {
        readonly property bool active: clockRoot.isStyle("capsules")
        anchors.centerIn: parent
        width: capRow.implicitWidth; height: capRow.implicitHeight
        opacity: active ? 1.0 : 0.0
        scale: active ? (clockRoot.hasMedia ? 0.82 : 1.0) : 0.72
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on scale   { NumberAnimation { duration: clockRoot.springSlow; easing.type: Easing.OutBack; easing.overshoot: 1.15 } }

        RowLayout {
            id: capRow
            spacing: 12
            LayoutMirroring.enabled: false
            Rectangle {
                implicitWidth: capH.implicitWidth + 56; implicitHeight: 140
                radius: height / 2
                color: clockRoot.mainTone
                Text {
                    id: capH
                    anchors.centerIn: parent
                    text: clockRoot.hourStr
                    font.family: Appearance.fontchang
                    font.pixelSize: 100; font.weight: clockRoot.mainWeight
                    color: Theme.m3_onPrimary
                }
            }
            ColumnLayout {
                spacing: 10
                Rectangle {
                    implicitWidth: capM.implicitWidth + 40; implicitHeight: 90
                    radius: 45
                    color: Theme.m3_tertiaryContainer
                    Text {
                        id: capM
                        anchors.centerIn: parent
                        text: clockRoot.minStr
                        font.family: Appearance.fontchang
                        font.pixelSize: 64; font.weight: Font.Black
                        color: Theme.m3_onTertiaryContainer
                    }
                }
                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: capS.implicitWidth + 28; implicitHeight: 40
                    radius: 20
                    color: Theme.m3_secondaryContainer
                    Text {
                        id: capS
                        anchors.centerIn: parent
                        text: clockRoot.secStr + " " + clockRoot.periodText()
                        font.pixelSize: 14; font.weight: Font.Black
                        color: Theme.m3_onSecondaryContainer
                    }
                }
            }
        }
    }

    // ===== 14. Outline =====
    Item {
        readonly property bool active: clockRoot.isStyle("outline")
        anchors.centerIn: parent
        width: outRow.implicitWidth; height: outRow.implicitHeight
        opacity: active ? 1.0 : 0.0
        scale: active ? (clockRoot.hasMedia ? 0.82 : 1.0) : 0.72
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on scale   { NumberAnimation { duration: clockRoot.springSlow; easing.type: Easing.OutBack; easing.overshoot: 1.15 } }

        RowLayout {
            id: outRow
            spacing: 10
            LayoutMirroring.enabled: false
            Text {
                text: clockRoot.hourStr
                font.family: Appearance.fontchang
                font.pixelSize: 150; font.weight: clockRoot.mainWeight
                color: Qt.alpha(clockRoot.mainTone, 0.06)
                style: Text.Outline
                styleColor: clockRoot.mainTone
            }
            Text {
                text: clockRoot.minStr
                font.family: Appearance.fontchang
                font.pixelSize: 150; font.weight: Font.Black
                color: Theme.m3_onSurface
            }
        }
    }

    // ===== 15. Date Card =====
    Item {
        readonly property bool active: clockRoot.isStyle("datecard")
        anchors.centerIn: parent
        width: dcRow.implicitWidth; height: dcRow.implicitHeight
        opacity: active ? 1.0 : 0.0
        scale: active ? (clockRoot.hasMedia ? 0.82 : 1.0) : 0.72
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on scale   { NumberAnimation { duration: clockRoot.springSlow; easing.type: Easing.OutBack; easing.overshoot: 1.15 } }

        RowLayout {
            id: dcRow
            spacing: 18
            LayoutMirroring.enabled: false
            Text {
                text: clockRoot.hourStr + ":" + clockRoot.minStr
                font.family: Appearance.fontchang
                font.pixelSize: 118; font.weight: clockRoot.mainWeight
                color: clockRoot.mainTone
            }
            Rectangle {
                implicitWidth: dcCol.implicitWidth + 34
                implicitHeight: dcCol.implicitHeight + 28
                radius: 30
                color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.82)
                border.width: 1.5
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.5)
                ColumnLayout {
                    id: dcCol
                    anchors.centerIn: parent
                    spacing: 0
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: clockRoot.context.digits(clockRoot.currentDate.getDate())
                        font.family: Appearance.fontchang
                        font.pixelSize: 54; font.weight: Font.Black
                        color: Theme.m3_tertiary
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: clockRoot.dayName
                        font.pixelSize: 15; font.weight: Font.Bold
                        color: Theme.m3_onSurface
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: clockRoot.monthName
                        font.pixelSize: 12
                        color: Theme.m3_onSurfaceVariant
                    }
                }
            }
        }
    }

    // ===== 16. Dots =====
    Item {
        readonly property bool active: clockRoot.isStyle("dots")
        anchors.centerIn: parent
        width: clockRoot.hasMedia ? 184 : 240; height: width
        opacity: active ? 1.0 : 0.0
        scale: active ? (clockRoot.hasMedia ? 0.82 : 1.0) : 0.72
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on scale   { NumberAnimation { duration: clockRoot.springSlow; easing.type: Easing.OutBack; easing.overshoot: 1.15 } }

        Repeater {
            model: 60
            delegate: Item {
                id: dotSlot
                required property int index
                anchors.fill: parent
                rotation: index * 6
                readonly property bool lit: index <= clockRoot.rawSeconds
                readonly property bool head: index === clockRoot.rawSeconds
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 2
                    width: dotSlot.head ? 7 : (dotSlot.index % 5 === 0 ? 6 : 4)
                    height: width; radius: width / 2
                    color: dotSlot.head ? Theme.m3_tertiary
                         : (dotSlot.lit ? clockRoot.mainTone : Qt.alpha(Theme.m3_onSurface, 0.14))
                    Behavior on color { ColorAnimation { duration: 160 } }
                    Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                }
            }
        }

        ColumnLayout {
            anchors.centerIn: parent
            spacing: -6
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: clockRoot.hourStr
                font.family: Appearance.fontchang
                font.pixelSize: clockRoot.hasMedia ? 52 : 68
                font.weight: clockRoot.mainWeight
                color: Theme.m3_onSurface
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: clockRoot.minStr
                font.family: Appearance.fontchang
                font.pixelSize: clockRoot.hasMedia ? 52 : 68
                font.weight: Font.Bold
                color: clockRoot.mainTone
            }
        }
    }

    // ===== 17. Desktop Analog (بدون بطاقة) =====
    Item {
        id: deskRoot
        readonly property bool active: clockRoot.isStyle("desk")
        anchors.centerIn: parent
        width: 175; height: 175
        opacity: active ? 1.0 : 0.0
        scale: active ? (clockRoot.hasMedia ? 0.9 : 1.0) : 0.72
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on scale   { NumberAnimation { duration: clockRoot.springSlow; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }

        ShapeCanvas {
            anchors.centerIn: parent
            implicitWidth: 175
            implicitHeight: 175
            color: Qt.alpha(Theme.m3_primaryContainer, 0.45)
            z: -1
            roundedPolygon: IconShapeRegistry.getPolygon("cookie12Sided")

            RotationAnimation on rotation {
                running: deskRoot.active && !clockRoot.dimmed
                loops: Animation.Infinite
                from: 0; to: 360; duration: 90000
            }
        }

        Item {
            width: 170; height: 170
            anchors.centerIn: parent

            Repeater {
                model: 60
                delegate: Rectangle {
                    required property int index
                    readonly property bool isHour: index % 5 === 0
                    width: isHour ? 4 : 2
                    height: isHour ? 14 : 6
                    radius: width / 2
                    color: isHour
                        ? Qt.alpha(Theme.m3_onSurface, 0.95)
                        : Qt.alpha(Theme.m3_onSurfaceVariant, 0.35)
                    anchors.centerIn: parent
                    antialiasing: true
                    transform: [
                        Rotation { origin.x: width / 2; origin.y: 65; angle: index * 6 },
                        Translate { y: -58 }
                    ]
                }
            }

            Item {
                width: 1; height: 1
                anchors.centerIn: parent
                rotation: clockRoot.deskHourAngle
                Rectangle {
                    width: 8; height: 50; radius: 4
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: -40
                    color: Theme.m3_onSurface
                    antialiasing: true
                }
            }

            Item {
                width: 1; height: 1
                anchors.centerIn: parent
                rotation: clockRoot.deskMinuteAngle
                Rectangle {
                    width: 6; height: 70; radius: 3
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: -55
                    color: Qt.alpha(clockRoot.mainTone, 0.9)
                    antialiasing: true
                }
            }

            Item {
                width: 1; height: 1
                anchors.centerIn: parent
                rotation: clockRoot.deskSecondAngle
                Rectangle {
                    width: 2; height: 95; radius: 1
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: -64
                    color: Theme.m3_tertiary
                    antialiasing: true
                }
            }

            Rectangle {
                anchors.centerIn: parent
                width: 18; height: 18; radius: 9
                color: Theme.m3_surface
                border.width: 4
                border.color: Theme.m3_onSurface
                Rectangle {
                    anchors.centerIn: parent
                    width: 4; height: 4; radius: 2
                    color: Theme.m3_tertiary
                }
            }
        }
    }

    // ===== 18. Swiss Analog (بدون بطاقة) =====
    Item {
        id: swissRoot
        readonly property bool active: clockRoot.isStyle("swiss")
        readonly property int dialSize: 196
        readonly property real cxy: dialSize / 2
        anchors.centerIn: parent
        width: 220; height: 220
        opacity: active ? 1.0 : 0.0
        scale: active ? (clockRoot.hasMedia ? 0.88 : 1.0) : 0.72
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on scale   { NumberAnimation { duration: clockRoot.springSlow; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }

        ShapeCanvas {
            anchors.centerIn: parent
            implicitWidth: 220
            implicitHeight: 220
            color: Theme.m3_surfaceContainer
            roundedPolygon: IconShapeRegistry.getPolygon("cookie12Sided")
            z: -5
        }

        Item {
            id: swissDial
            width: swissRoot.dialSize; height: swissRoot.dialSize
            anchors.centerIn: parent

            Repeater {
                model: 60
                delegate: Rectangle {
                    required property int index
                    readonly property bool isHour: index % 5 === 0
                    readonly property real angleDeg: index * 6
                    readonly property real angleRad: angleDeg * Math.PI / 180
                    readonly property real tickRadius: swissRoot.cxy - 14
                    width: isHour ? 3 : 1
                    height: isHour ? 12 : 4
                    radius: width / 2
                    color: isHour
                           ? Qt.alpha(Theme.m3_onSurface, 0.86)
                           : Qt.alpha(Theme.m3_onSurfaceVariant, 0.20)
                    antialiasing: true
                    x: swissRoot.cxy - width / 2 + Math.sin(angleRad) * tickRadius
                    y: swissRoot.cxy - height / 2 - Math.cos(angleRad) * tickRadius
                    rotation: angleDeg
                }
            }

            Repeater {
                model: 12
                delegate: Text {
                    required property int index
                    readonly property bool isMain: index % 3 === 0
                    readonly property real angleRad: (index * 30 - 90) * Math.PI / 180
                    text: clockRoot.context.digits(index === 0 ? 12 : index)
                    font.pixelSize: isMain ? 17 : 13
                    font.weight: isMain ? Font.Bold : Font.DemiBold
                    color: isMain
                           ? Qt.alpha(Theme.m3_onSurface, 0.95)
                           : Qt.alpha(Theme.m3_onSurface, 0.64)
                    x: (swissDial.width - implicitWidth) / 2 + Math.cos(angleRad) * 54
                    y: (swissDial.height - implicitHeight) / 2 + Math.sin(angleRad) * 54
                }
            }

            Rectangle {
                width: 76; height: 24; radius: 12
                anchors.centerIn: parent
                anchors.verticalCenterOffset: 26
                color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.88)
                border.width: 1
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.10)
                z: -2
                Text {
                    anchors.centerIn: parent
                    text: clockRoot.currentDate.toLocaleDateString(
                              Qt.locale(clockRoot.context.lang === "ar" ? "ar" : "en"), "ddd d MMM")
                    font.pixelSize: 10
                    font.weight: Font.Medium
                    font.letterSpacing: 0.25
                    color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.78)
                }
            }

            Item {
                anchors.fill: parent
                layer.enabled: swissRoot.active
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowColor: Qt.rgba(0, 0, 0, 0.16)
                    shadowBlur: 0.55
                    shadowVerticalOffset: 3
                    shadowHorizontalOffset: 1
                }

                Item {
                    width: 1; height: 1
                    anchors.centerIn: parent
                    rotation: clockRoot.deskHourAngle
                    Rectangle {
                        width: 6; height: 39; radius: 3
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: -39
                        color: Theme.m3_onSurface
                        antialiasing: true
                    }
                    Rectangle {
                        width: 6; height: 15; radius: 3
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 0
                        color: Theme.m3_onSurface
                        antialiasing: true
                    }
                }

                Item {
                    width: 1; height: 1
                    anchors.centerIn: parent
                    rotation: clockRoot.deskMinuteAngle
                    Rectangle {
                        width: 4; height: 58; radius: 2
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: -58
                        color: Qt.alpha(clockRoot.mainTone, 0.95)
                        antialiasing: true
                    }
                    Rectangle {
                        width: 4; height: 19; radius: 2
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 0
                        color: Qt.alpha(clockRoot.mainTone, 0.95)
                        antialiasing: true
                    }
                }

                Item {
                    width: 1; height: 1
                    anchors.centerIn: parent
                    rotation: clockRoot.deskSecondAngle
                    Rectangle {
                        width: 2; height: 63; radius: 1
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: -63
                        color: Theme.m3_tertiary
                        antialiasing: true
                    }
                    Rectangle {
                        width: 2; height: 24; radius: 1
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 0
                        color: Theme.m3_tertiary
                        antialiasing: true
                    }
                    Rectangle {
                        width: 7; height: 7; radius: 3.5
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: -67
                        color: Theme.m3_tertiary
                    }
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: 16; height: 16; radius: 8
                    color: Theme.m3_surface
                    border.width: 2.5
                    border.color: Theme.m3_onSurface
                    Rectangle {
                        anchors.centerIn: parent
                        width: 4; height: 4; radius: 2
                        color: Theme.m3_tertiary
                    }
                }
            }
        }
    }

    // ===== وضع المصادقة المضغوط =====
    RowLayout {
        anchors.centerIn: parent
        spacing: 6
        LayoutMirroring.enabled: false
        opacity: clockRoot.compact ? 1.0 : 0.0
        scale: clockRoot.compact ? 1.0 : 0.72
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
        Behavior on scale   { NumberAnimation { duration: clockRoot.springMedium; easing.type: Easing.OutBack } }

        Text {
            font.family: Appearance.fontchang
            text: clockRoot.hourStr
            font.pixelSize: 104; font.weight: clockRoot.mainWeight; color: Theme.m3_onSurface
        }
        Text {
            font.family: Appearance.fontchang
            text: ":"
            font.pixelSize: 96; font.weight: Font.Bold; color: clockRoot.mainTone
            SequentialAnimation on opacity {
                running: clockRoot.compact && !clockRoot.dimmed
                loops: Animation.Infinite
                NumberAnimation { to: 0.25; duration: 650 }
                NumberAnimation { to: 1.0; duration: 650 }
            }
        }
        Text {
            font.family: Appearance.fontchang
            text: clockRoot.minStr
            font.pixelSize: 104; font.weight: Font.Bold; color: clockRoot.mainTone
        }
    }
}